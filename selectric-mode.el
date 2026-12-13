;;; selectric-mode.el --- IBM Selectric mode for Emacs  -*- lexical-binding: t; -*-

;; Author: Ricardo Bánffy <rbanffy@gmail.com>
;; Maintainer: Ricardo Banffy <rbanffy@gmail.com>
;; URL: https://github.com/rbanffy/selectric-mode
;; Keywords: multimedia, convenience, typewriter, selectric
;; Version: 1.4.3

;; Copyright (C) 2015-2020  Ricardo Bánffy

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This minor mode plays the sound of an IBM Selectric typewriter as
;; you type.

;;; Code:

(defgroup selectric nil
  "Options for Selectric typewriter sounds."
  :group 'multimedia)

(defcustom selectric-margin-bell t
  "Whether to ring the bell when typing crosses the fill column."
  :type 'boolean
  :group 'selectric)

(defconst selectric-files-path (file-name-directory load-file-name))

(defvar selectric-mode-map (make-sparse-keymap) "Selectric mode's keymap.")

(defvar selectric-mode nil
  "Non-nil when Selectric mode is enabled.")

(defvar selectric-affected-bindings-list
  '("<up>" "<down>" "<right>" "<left>" "DEL" "C-d")
  "The keys that make a carriage movement sound.")

(defvar-local selectric--previous-column nil
  "Column where the current command started.")

(defun selectric-audio-player-command ()
  "Return the platform's preferred audio player command."
  (if (eq system-type 'darwin)
      "afplay"
    "aplay"))

(defun selectric-find-audio-player ()
  "Return the absolute path to the preferred audio player, or nil."
  (executable-find (selectric-audio-player-command)))

(defun selectric-remove-hooks ()
  "Remove the hooks that implement Selectric mode."
  (remove-hook 'pre-command-hook 'selectric-maybe-move-sound)
  (remove-hook 'pre-command-hook 'selectric-record-column)
  (remove-hook 'post-self-insert-hook 'selectric-type-sound))

(defun selectric-make-sound (sound-file-name)
  "Play sound from file SOUND-FILE-NAME using platform-appropriate program."
  (let ((player (selectric-find-audio-player)))
    (if player
        (start-process "*Messages*" nil player sound-file-name)
      (when selectric-mode
        (setq selectric-mode nil)
        (selectric-remove-hooks)
        (force-mode-line-update t))
      (message "Selectric mode: audio player %s is not available"
               (selectric-audio-player-command)))))

(defun selectric-type-sound ()
  "Make the sound of the printing element hitting the paper."
  (selectric-make-sound (format "%sselectric-type.wav" selectric-files-path))
  (when (and selectric-margin-bell
             (not (minibufferp))
             selectric--previous-column
             (< selectric--previous-column (current-fill-column))
             (>= (current-column) (current-fill-column)))
    (selectric-make-sound (format "%sping.wav" selectric-files-path))))

(defun selectric-record-column ()
  "Record point's column before the current command."
  (setq selectric--previous-column (current-column)))

(defun selectric-move-sound ()
  "Make the carriage movement sound."
  (selectric-make-sound (format "%sselectric-move.wav" selectric-files-path)))

(defun selectric-maybe-move-sound ()
  "Play the carriage sound when an affected key invoked this command."
  (let ((keys (this-single-command-keys)))
    (when (catch 'affected
            (dolist (key selectric-affected-bindings-list)
              (when (equal keys (kbd key))
                (throw 'affected t))))
      (selectric-move-sound))))

;;;###autoload
(define-minor-mode selectric-mode
  "Toggle Selectric mode.
Interactively with no argument, this command toggles the mode.  A
positive prefix argument enables the mode, any other prefix
argument disables it.  From Lisp, argument omitted or nil enables
the mode, `toggle' toggles the state.

When Selectric mode is enabled, your Emacs will sound like an IBM
Selectric typewriter."
  :global t
  ;; The initial value.
  :init-value nil
  ;; The indicator for the mode line.
  :lighter " Selectric"
  :group 'selectric
  :keymap selectric-mode-map

  (if selectric-mode
      (if (selectric-find-audio-player)
          (progn
            (add-hook 'pre-command-hook 'selectric-maybe-move-sound)
            (add-hook 'pre-command-hook 'selectric-record-column)
            (add-hook 'post-self-insert-hook 'selectric-type-sound)
            (selectric-record-column)
            (selectric-type-sound))
        (setq selectric-mode nil)
        (selectric-remove-hooks)
        (force-mode-line-update t)
        (user-error "Selectric mode cannot start: audio player %s is not available"
                    (selectric-audio-player-command)))
    (progn
      (selectric-remove-hooks)
      (selectric-move-sound)))
  )

(provide 'selectric-mode)
;;; selectric-mode.el ends here
