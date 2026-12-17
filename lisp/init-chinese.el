;;; init-chinese.el --- Flypy input with Rimel  -*- lexical-binding: t -*-

;;; Commentary:
;; See tools/setup-rime.sh for the native module and local dictionaries.

;;; Code:

(defvar liberime-user-data-dir)
(defvar liberime-module-file)
(defvar rimel-schema)
(defvar rimel-show-candidate)
(defvar rimel-disable-predicates)
(defvar rimel--current-input-key)
(defvar rimel-keymap)

(setq default-input-method "rimel"
      liberime-user-data-dir (locate-user-emacs-file "var/rime/")
      rimel-schema "flypy"
      rimel-show-candidate 'prompt)
(when my-macos-p
  (setq liberime-module-file (locate-user-emacs-file "var/liberime-core.dylib")))

(with-eval-after-load 'rimel
  ;; Let General distinguish a literal comma from the Insert binding , /.
  (add-to-list 'rimel-disable-predicates (lambda () (eq rimel--current-input-key ?,)))
  ;; Terminals send ASCII ESC rather than the graphical <escape> event.
  (add-to-list 'rimel-keymap '(27 . "<escape>")))

(defun my-toggle-input-method ()
  "Toggle input in Insert, or enter Insert with the input method enabled."
  (interactive)
  (when (and my-macos-p (equal default-input-method "rimel")
             (not current-input-method) (not (file-readable-p liberime-module-file)))
    (user-error "Run tools/setup-rime.sh in your Emacs configuration directory first"))
  (if (and (my-evil-mode-p) (not (evil-insert-state-p)))
      (progn
        (evil-insert-state)
        ;; Evil may already have restored the buffer's input method.
        (unless current-input-method (toggle-input-method)))
    (toggle-input-method)))

(defun my-report-input-method (&rest _args)
  "Report an active input method on entering Insert."
  (when current-input-method (message "IME on!")))
(advice-add 'evil-insert-state :after #'my-report-input-method)

(global-set-key (kbd "C-\\") 'my-toggle-input-method)

(provide 'init-chinese)
;;; init-chinese.el ends here
