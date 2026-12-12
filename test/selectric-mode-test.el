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

;; The WAV files ship alongside the Lisp file, so verify that the package
;; remains usable when installed without relying on files outside the repo.
(ert-deftest selectric-mode-test-assets-are-available ()
  (dolist (file '("selectric-type.wav" "selectric-move.wav" "ping.wav"))
    (should (file-exists-p (expand-file-name file selectric-files-path)))))

;; Enabling and disabling the global mode must not leak its insertion hook
;; into later sessions; suppress audio because process playback is irrelevant.
(ert-deftest selectric-mode-test-hook-lifecycle ()
  (let ((selectric-mode nil))
    (cl-letf (((symbol-function 'selectric-make-sound) #'ignore))
      (unwind-protect
          (progn
            (selectric-mode 1)
            (should (memq #'selectric-type-sound post-self-insert-hook))
            (selectric-mode -1)
            (should-not (memq #'selectric-type-sound post-self-insert-hook)))
        (selectric-mode -1)))))

;; Overridden movement/deletion keys must still run the command that was
;; bound before enabling the mode, and must add the carriage sound.
(ert-deftest selectric-mode-test-forwards-affected-binding ()
  (let ((selectric-mode nil)
        (selectric-test-original-command-called nil)
        (sound-files nil)
        (original-binding (global-key-binding (kbd "C-d"))))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file sound-files))))
      (unwind-protect
          (progn
            (global-set-key (kbd "C-d") #'selectric-test-original-command)
            (selectric-mode 1)
            (setq sound-files nil)
            (call-interactively
             (lookup-key selectric-mode-map (kbd "C-d")))
            (should selectric-test-original-command-called)
            (should (equal (list (expand-file-name
                                  "selectric-move.wav"
                                  selectric-files-path))
                           sound-files)))
        (selectric-mode -1)
        (global-set-key (kbd "C-d") original-binding)))))

;; At the fill column, an insertion should play the normal type sound followed
;; by the margin bell. The temp buffer supplies a deterministic column.
(ert-deftest selectric-mode-test-type-sound ()
  (let ((played nil))
    (cl-letf (((symbol-function 'selectric-make-sound)
               (lambda (file)
                 (push file played)))
              ((symbol-function 'minibufferp)
               (lambda (&optional _buffer) nil)))
      (with-temp-buffer
        (let ((fill-column 1))
          (insert "x")
          (selectric-type-sound)))
      (should (equal played
                     (list (expand-file-name "ping.wav"
                                             selectric-files-path)
                           (expand-file-name "selectric-type.wav"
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
