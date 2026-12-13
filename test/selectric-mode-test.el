;;; selectric-mode-test.el --- Tests for selectric-mode  -*- lexical-binding: t; -*-

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'selectric-mode)

(defvar selectric-test-original-command-called nil)

(defun selectric-test-original-command ()
  "Record that a command wrapped by Selectric mode was called."
  (interactive)
  (setq selectric-test-original-command-called t))

(defmacro selectric-mode-test-with-player (&rest body)
  "Run BODY as though the preferred audio player is available."
  (declare (indent 0) (debug t))
  `(cl-letf (((symbol-function 'selectric-find-audio-player)
              (lambda () "/test/audio-player")))
     ,@body))

;; The WAV files ship alongside the Lisp file, so verify that the package
;; remains usable when installed without relying on files outside the repo.
(ert-deftest selectric-mode-test-assets-are-available ()
  (dolist (file '("selectric-type.wav" "selectric-move.wav" "ping.wav"))
    (should (file-exists-p (expand-file-name file selectric-files-path)))))

;; Enabling and disabling the global mode must not leak either sound hook
;; into later sessions; suppress audio because process playback is irrelevant.
(ert-deftest selectric-mode-test-hook-lifecycle ()
  (let ((selectric-mode nil))
    (selectric-mode-test-with-player
     (cl-letf (((symbol-function 'selectric-make-sound) #'ignore))
       (unwind-protect
           (progn
             (selectric-mode 1)
             (should (memq #'selectric-maybe-move-sound pre-command-hook))
             (should (memq #'selectric-record-column pre-command-hook))
             (should (memq #'selectric-type-sound post-self-insert-hook))
             (selectric-mode -1)
             (should-not (memq #'selectric-maybe-move-sound pre-command-hook))
             (should-not (memq #'selectric-record-column pre-command-hook))
             (should-not (memq #'selectric-type-sound post-self-insert-hook)))
         (selectric-mode -1))))))

;; Sound hooks must observe affected keys without rebinding them, so major and
;; buffer-local keymaps continue to control which command runs.
(ert-deftest selectric-mode-test-preserves-local-binding ()
  (let ((selectric-mode nil)
        (selectric-test-original-command-called nil)
        (sound-files nil))
    (selectric-mode-test-with-player
     (cl-letf (((symbol-function 'selectric-make-sound)
                (lambda (file)
                  (push file sound-files)))
               ((symbol-function 'this-single-command-keys)
                (lambda () (kbd "C-d"))))
       (unwind-protect
           (with-temp-buffer
             (local-set-key (kbd "C-d") #'selectric-test-original-command)
             (selectric-mode 1)
             (setq sound-files nil)
             (should (eq (key-binding (kbd "C-d"))
                         #'selectric-test-original-command))
             (selectric-maybe-move-sound)
             (call-interactively (key-binding (kbd "C-d")))
             (should selectric-test-original-command-called)
             (should (equal (list (expand-file-name
                                   "selectric-move.wav"
                                   selectric-files-path))
                            sound-files)))
         (selectric-mode -1))))))

;; Unbound affected keys must remain unbound.  Replaying a saved nil binding
;; with `call-interactively' used to fail when such a key was pressed.
(ert-deftest selectric-mode-test-preserves-unbound-key ()
  (let ((selectric-mode nil)
        (selectric-affected-bindings-list '("<f13>")))
    (selectric-mode-test-with-player
     (cl-letf (((symbol-function 'selectric-make-sound) #'ignore))
       (unwind-protect
           (progn
             (should-not (global-key-binding (kbd "<f13>")))
             (selectric-mode 1)
             (should-not (global-key-binding (kbd "<f13>")))
             (selectric-mode -1)
             (should-not (global-key-binding (kbd "<f13>"))))
         (selectric-mode -1))))))

(ert-deftest selectric-mode-test-does-not-activate-without-player ()
  (let ((selectric-mode nil))
    (cl-letf (((symbol-function 'selectric-find-audio-player)
               (lambda () nil)))
      (should-error (selectric-mode 1) :type 'user-error)
      (should-not selectric-mode)
      (should-not (memq #'selectric-maybe-move-sound pre-command-hook))
      (should-not (memq #'selectric-record-column pre-command-hook))
      (should-not (memq #'selectric-type-sound post-self-insert-hook)))))

(ert-deftest selectric-mode-test-failed-reenable-removes-existing-hooks ()
  (let ((selectric-mode nil)
        (player "/test/audio-player"))
    (cl-letf (((symbol-function 'selectric-find-audio-player)
               (lambda () player))
              ((symbol-function 'selectric-make-sound) #'ignore))
      (unwind-protect
          (progn
            (selectric-mode 1)
            (setq player nil)
            (should-error (selectric-mode 1) :type 'user-error)
            (should-not selectric-mode)
            (should-not (memq #'selectric-maybe-move-sound pre-command-hook))
            (should-not (memq #'selectric-record-column pre-command-hook))
            (should-not (memq #'selectric-type-sound post-self-insert-hook)))
        (selectric-mode -1)))))

(ert-deftest selectric-mode-test-disables-when-player-becomes-unavailable ()
  (let ((selectric-mode nil)
        (player "/test/audio-player"))
    (cl-letf (((symbol-function 'selectric-find-audio-player)
               (lambda () player))
              ((symbol-function 'start-process) #'ignore))
      (unwind-protect
          (progn
            (selectric-mode 1)
            (setq player nil)
            (selectric-type-sound)
            (should-not selectric-mode)
            (should-not (memq #'selectric-maybe-move-sound pre-command-hook))
            (should-not (memq #'selectric-record-column pre-command-hook))
            (should-not (memq #'selectric-type-sound post-self-insert-hook)))
        (selectric-mode -1)))))

;; Crossing the fill column should play the normal type sound followed by the
;; margin bell, even when a single insertion moves beyond the margin.
(ert-deftest selectric-mode-test-type-sound-crosses-margin ()
  (let ((played nil))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file played)))
              ((symbol-function 'minibufferp)
               (lambda (&optional _buffer) nil)))
      (with-temp-buffer
        (let ((fill-column 1))
          (selectric-record-column)
          (insert "xy")
          (selectric-type-sound)))
      (should (equal played
                     (list (expand-file-name "ping.wav"
                                             selectric-files-path)
                           (expand-file-name "selectric-type.wav"
                                             selectric-files-path)))))))

;; Once the margin has been crossed, typing farther on the line must not ring
;; repeatedly.
(ert-deftest selectric-mode-test-type-sound-does-not-ring-past-margin ()
  (let ((played nil))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file played)))
              ((symbol-function 'minibufferp)
               (lambda (&optional _buffer) nil)))
      (with-temp-buffer
        (let ((fill-column 1))
          (insert "xy")
          (selectric-record-column)
          (insert "z")
          (selectric-type-sound)))
      (should (equal played
                     (list (expand-file-name "selectric-type.wav"
                                             selectric-files-path)))))))

(ert-deftest selectric-mode-test-margin-bell-can-be-disabled ()
  (let ((played nil)
        (selectric-margin-bell nil))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file played)))
              ((symbol-function 'minibufferp)
               (lambda (&optional _buffer) nil)))
      (with-temp-buffer
        (let ((fill-column 1))
          (selectric-record-column)
          (insert "x")
          (selectric-type-sound)))
      (should (equal played
                     (list (expand-file-name "selectric-type.wav"
                                             selectric-files-path)))))))

;; Minibuffer input is still typing, but the margin bell should not distract
;; users there because minibuffer layout is unrelated to text fill.
(ert-deftest selectric-mode-test-type-sound-never-pings-in-minibuffer ()
  (let ((played nil))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file played)))
              ((symbol-function 'minibufferp)
               (lambda (&optional _buffer) t)))
      (selectric-type-sound)
      (should (equal played
                     (list (expand-file-name "selectric-type.wav"
                                             selectric-files-path)))))))

(provide 'selectric-mode-test)
;;; selectric-mode-test.el ends here
