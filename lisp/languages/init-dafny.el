;;; init-dafny.el --- Dafny editing and verification  -*- lexical-binding: t -*-

;;; Code:

(require-package 'boogie-friends)

(declare-function eglot-managed-p "eglot")
(declare-function eglot-flymake-backend "eglot")
(declare-function flymake-start "flymake")
(defvar flymake-mode)
(defvar eglot-server-programs)
(defvar dafny-mode-map)
(defvar flycheck-dafny-executable)

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(dafny-mode . ("dafny" "server"))))

(defun my-dafny-compile (command)
  "Save the current Dafny file and invoke COMMAND on it."
  (unless buffer-file-name (user-error "Save the buffer as a .dfy file first"))
  (unless (executable-find "dafny") (user-error "Dafny is missing from PATH"))
  (save-buffer)
  (compile (concat "dafny " command " " (shell-quote-argument buffer-file-name))))

(defun my-dafny-verify ()
  "Verify the current Dafny file."
  (interactive)
  (my-dafny-compile "verify"))

(defun my-dafny-run ()
  "Verify and run the current Dafny file using Python 3."
  (interactive)
  (my-dafny-compile "run --target py"))

(with-eval-after-load 'dafny-mode
  (setq flycheck-dafny-executable "dafny")
  (keymap-set dafny-mode-map "C-c C-c" #'my-dafny-verify)
  (keymap-set dafny-mode-map "C-c C-r" #'my-dafny-run))

;; Dafny pushes diagnostics from the connected server.  Displaying them
;; does not run the program or require trusting the file in Emacs 31.
(defalias 'my-dafny-diagnostics #'eglot-flymake-backend)
(put 'my-dafny-diagnostics 'flymake-always-safe t)

(defun my-dafny-enable-diagnostics ()
  "Accept diagnostics only while Eglot manages this Dafny buffer."
  (when (and (eglot-managed-p) flymake-mode)
    (setq-local flymake-diagnostic-functions '(my-dafny-diagnostics))
    (flymake-start)))

(defun my-dafny-mode-setup ()
  "Use Eglot and Flymake instead of the legacy Dafny checker."
  (flycheck-mode -1)
  (when (and buffer-file-name (not (file-remote-p buffer-file-name))
             (executable-find "dafny"))
    (add-hook 'eglot-managed-mode-hook #'my-dafny-enable-diagnostics nil t)
    (eglot-ensure)))
(add-hook 'dafny-mode-hook #'my-dafny-mode-setup)

(provide 'init-dafny)
;;; init-dafny.el ends here
