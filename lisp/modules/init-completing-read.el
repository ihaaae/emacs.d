;;; init-completing-read.el --- set up ui style  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'vertico)
(require-package 'consult)
(require-package 'orderless)
(require-package 'embark)
(require-package 'embark-consult)

(use-package vertico
  :ensure t
  :init
  (vertico-mode 1)

  :bind
  (:map vertico-map
        ("C-j" . vertico-next)           ;; next candidate
        ("C-k" . vertico-previous)       ;; previous candidate
        ("C-l" . vertico-insert)         ;; insert candidate
        ("C-M-j" . vertico-next-group)   ;; next group
        ("C-M-k" . vertico-previous-group) ;; previous group
        ("C-c C-r" . vertico-repeat)         ;; resume last session
        ("C-c C-s" . vertico-repeat-select)  ;; select from session history
        ;; navigate within same command's session history
        ("C-c C-p" . vertico-repeat-previous)
        ("C-c C-n" . vertico-repeat-next))

  :config
  (add-hook 'minibuffer-setup-hook #'vertico-repeat-save)
  (setq vertico-cycle t))
(global-set-key (kbd "C-c C-a") #'vertico-suspend)

;; (use-package savehist
;;   :init
;;   (savehist-mode 1)) ; "session.el' has similar functionality

(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion)))))

(use-package consult
  :ensure t
  :bind (("C-s" . consult-line)
         ;; outline
         ("M-g o" . consult-outline))
  :custom
  ;; disable live preview
  (consult-preview-key nil)
  ;; use "<" to narrow
  (consult-narrow-key "<"))

(use-package marginalia
  :ensure t
  :after vertico
  :config
  (marginalia-mode 1))

(use-package embark
  :ensure t
  :bind
  ("C-." . embark-act)         ;; M-o equivalent
  ("C-;" . embark-dwim)
  ("C-c C-o" . embark-export)
  ("C-h b" . embark-bindings)
  :config
  (require 'embark-consult)
  ;; press C-c C-p to edit in wgrep buffer
  (setf (alist-get 'fastctags-grep embark-exporters-alist)
        #'embark-consult-export-grep))

(setq completions-format 'one-column)
(setq completion-auto-help 'visible)
(setq completions-max-height 20)
(setq completions-detailed t)

(defun my-minibuffer-setup-hook ()
  "Set up mini buffer."
  (local-set-key (kbd "M-y") 'paste-from-x-clipboard)
  (local-set-key (kbd "C-k") 'kill-line)
  ;; enable sub-word movement in minibuffer
  (subword-mode 1))

;; @see http://bling.github.io/blog/2016/01/18/why-are-you-changing-gc-cons-threshold/
(add-hook 'minibuffer-setup-hook #'my-minibuffer-setup-hook)

(defun my-minibuffer-inactive-mode-hook-setup ()
  "Set up mini buffer so auto complete works."
  ;; Make `try-expand-dabbrev' from `hippie-expand' work in mini-buffer.
  ;; @see `he-dabbrev-beg', so we need re-define syntax for '/'.
  (set-syntax-table (let* ((table (make-syntax-table)))
                      (modify-syntax-entry ?/ "." table)
                      table)))
(add-hook 'minibuffer-inactive-mode-hook #'my-minibuffer-inactive-mode-hook-setup)

(my-comma-leader-def
  "xb" 'consult-buffer
  "ii" 'consult-imenu
  "ss" '(lambda () (interactive) (consult-line (my-selected-str t)))
  "vr" 'vertico-repeat)

(provide 'init-completing-read)
;;; init-completing-read.el ends here
