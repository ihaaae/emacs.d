;;; init-programming.el --- Programming configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'ws-butler)
(require-package 'flycheck)
(require-package 'apheleia)
(require-package 'ast-grep)
(require-package 'rainbow-delimiters)
(require-package 'highlight-symbol)
(require-package 'legalese)

(autoload 'legalese "legalese" "" t)
(autoload 'highlight-symbol "highlight-symbol" "" t)
(autoload 'highlight-symbol-next "highlight-symbol" "" t)
(autoload 'highlight-symbol-prev "highlight-symbol" "" t)
(autoload 'highlight-symbol-nav-mode "highlight-symbol" "" t)
(autoload 'highlight-symbol-query-replace "highlight-symbol" "" t)
(autoload 'tsr-rename "tsr" "" t)

(defun my-generic-prog-mode-hook-setup ()
  "Generic programming mode set up."
  (when (my-buffer-too-big-p)
    (when (my-should-use-minimum-resource)
      (font-lock-mode -1)))

  (when (featurep 'init-company) (my-company-ispell-setup))

  (hs-minor-mode 1) ; hide&show  code block

  (unless (my-buffer-file-temp-p)
    ;;  trim spaces from end of changed line
    (ws-butler-mode 1)

    (when (and (featurep 'init-spelling) (not (featurep 'esup-child)))
      ;; users can activate flymake or flycheck here
      ;; (flymake-mode 1)
      (unless my-disable-wucuo
        (my-ensure 'wucuo)
        (setq-local ispell-extra-args (my-detect-ispell-args t))
        (wucuo-start)))

    ;; fic-mode has performance issue on 5000 line C++, use `consult-line' instead

    ;; don't spell check double words
    (setq-local wucuo-flyspell-check-doublon nil)
    ;; @see http://emacsredux.com/blog/2013/04/21/camelcase-aware-editing/
    (unless (derived-mode-p 'js2-mode)
      (subword-mode 1))

    ;; eldoc, show API doc in minibuffer echo area
    ;; (turn-on-eldoc-mode)
    ;; show trailing spaces in a programming mod
    (setq show-trailing-whitespace t)))
(add-hook 'prog-mode-hook #'my-generic-prog-mode-hook-setup)

(use-package apheleia
  :ensure t
  :config
  (push '(sh-mode . shfmt) apheleia-mode-alist))

(use-package ast-grep :ensure t)

;; {{ treesit setup
(my-ensure 'treesit)

;; ;; The grammar repositories and git tags support emacs 30.1
;; (setopt treesit-language-source-alist
;;         '((c "https://github.com/tree-sitter/tree-sitter-c" "v0.23.6")
;;           (cpp "https://github.com/tree-sitter/tree-sitter-cpp" "v0.23.4")
;;           (python "https://github.com/tree-sitter/tree-sitter-python" "v0.23.6")
;;           (rust "https://github.com/tree-sitter/tree-sitter-rust" "v0.23.3")
;;           (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "v0.23.2" "typescript/src")
;;           (tsx "https://github.com/tree-sitter/tree-sitter-typescript" "v0.23.2" "tsx/src")))

;; M-x treesit-install-language-grammar RET language RET

;; Major mode mappings
(defvar my-treesit-mode-alist
  '((python-mode python-ts-mode python)
    (rust-mode rust-ts-mode rust)
    (c-mode c-ts-mode c)
    (c++-mode c++-ts-mode cpp)
    (typescript-mode typescript-ts-mode typescript)
    (sh-mode bash-ts-mode bash))
  "Major mode, Tree-sitter mode and grammar mappings.")

;; Apply mappings when grammar is available
(dolist (item my-treesit-mode-alist)
  (let ((old  (nth 0 item))
        (new  (nth 1 item))
        (lang (nth 2 item)))
    (when (and (treesit-ready-p lang t)
               (fboundp new))
      (add-to-list 'major-mode-remap-alist
                   (cons old new)))))

(when (and (treesit-ready-p 'tsx t) (fboundp 'tsx-ts-mode))
  ;; M-x treesit-install-language-grammar RET tsx RET
  (my-add-auto-mode 'tsx-ts-mode "\\.[jt]sx\\'" ))
;; }}


;; {{ Rename function&variable name
(defvar my-web-mode-element-rename-previous-tag nil
  "Used by `my-rename-thing-at-point'.")

(defun my-rename-thing-at-point (&optional n)
  "Rename thing at point.
If N > 0 and in html, repeating previous tag name operation.
If N > 0 and in js, only occurrences in current N lines are renamed."
  (interactive "P")
  (cond
   ((eq major-mode 'web-mode)
    (unless (and n my-web-mode-element-rename-previous-tag)
      (setq my-web-mode-element-rename-previous-tag (read-string "New tag name? ")))
    (web-mode-element-rename my-web-mode-element-rename-previous-tag))

   ((derived-mode-p 'js2-mode)
    ;; use `js2-mode' parser, much smarter and works in any scope
    (js2hl-rename-thing-at-point n))

   ((memq major-mode '(tsx-ts-mode typescript-ts-mode))
    (call-interactively #'tsr-rename))

   (t
    (message "Only used in `web-mode', `js2-mode', or major modes using tree-sitter."))))
;; }}

(with-eval-after-load 'flymake
  ;; if `flymake-no-changes-timeout' is nil, linting code ONLY after saving buffer.
  ;; This might speeds up Emacs if some some kind of auto-save package is used
  (setq flymake-no-changes-timeout 1))

(my-comma-leader-def
  "as" 'ast-grep-search
  "ag" 'ast-grep-rewrite
  "rv" 'my-rename-thing-at-point)

(provide 'init-programming)
;;; init-programming.el ends here
