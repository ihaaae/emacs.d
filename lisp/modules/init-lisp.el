;;; init-lisp.el --- Lisp setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'paredit)
(require-package 'elpa-mirror)
(require-package 'package-lint) ; for package developer only

(autoload 'elpamr-create-mirror-for-installed "elpa-mirror" "" t)

;; {{ lisp like language
;; racket
(my-add-auto-mode 'lisp-mode "\\.rkt\\'")
(my-add-auto-mode 'emacs-lisp-mode
                  "\\.emacs-project\\'"
                  "archive-contents\\'"
                  "\\.emacs_workgroups\\'"
                  "\\.emacs\\.bmk\\'" )
;; }}

(defun my-show-scratch-buffer-message ()
  "Show something in scratch buffer."
  (let* ((fortune-prog (or (executable-find "fortune-zh")
                           (executable-find "fortune"))))

    (my-ensure 'ansi-color)
    (cond
     (fortune-prog
      (format
       ";; %s\n\n"
       (replace-regexp-in-string
        "\n"
        "\n;; " ; comment each line
        (ansi-color-filter-apply
         (shell-command-to-string (concat "FORTUNEZH_NOCOLOR=1 " fortune-prog))))))
     (t
      (concat ";; Happy hacking "
              (or user-login-name "")
              " - Emacs loves you!\n\n")))))

(setq-default initial-scratch-message (my-show-scratch-buffer-message))

;; A quick way to jump to the definition of a function given its key binding
(global-set-key (kbd "C-h K") 'find-function-on-key)

(with-eval-after-load 'paredit
  (diminish 'paredit-mode " Par"))

(defvar paredit-minibuffer-commands
  '(eval-expression
    pp-eval-expression
    eval-expression-with-eldoc
    ibuffer-do-eval
    ibuffer-do-view-and-eval)
  "Interactive commands for which paredit should be enabled in the minibuffer.")

(defun my-lisp-setup ()
  "Enable features useful in any Lisp mode."
  (enable-paredit-mode)
  (rainbow-delimiters-mode t)
  (turn-on-eldoc-mode))

(let* ((hooks '(lisp-mode-hook
                inferior-lisp-mode-hook)))
  (dolist (hook hooks)
    (add-hook hook 'my-lisp-setup)))

(defun my-elisp-mode-hook-setup ()
  "Set up elisp."
  (unless (my-buffer-file-temp-p)
    (my-ensure 'eldoc)
    (turn-on-eldoc-mode)
    (enable-paredit-mode)
    (rainbow-delimiters-mode t)

    ;; Locally set `hippie-expand' completion functions for use with Emacs Lisp.
    (make-local-variable 'hippie-expand-try-functions-list)
    (push 'try-complete-lisp-symbol hippie-expand-try-functions-list)
    (push 'try-complete-lisp-symbol-partially hippie-expand-try-functions-list)

    (checkdoc-minor-mode 1)))

(add-hook 'emacs-lisp-mode-hook #'my-elisp-mode-hook-setup)

(provide 'init-lisp)
;;; init-lisp.el ends here
