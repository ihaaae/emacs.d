;;; init-markdown.el --- Markdown configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'markdown-mode)

(autoload 'markdown-mode "markdown-mode" "Mode for editing Markdown documents" t)

(my-add-auto-mode 'markdown-mode "\\.\\(m[k]d\\|markdown\\)\\'")

;; {{ markdown
(defun my-markdown-mode-hook-setup ()
  "Set up markdown."
  ;; makes markdown tables saner via `orgtbl-mode'
  ;; Stolen from http://stackoverflow.com/a/26297700
  ;; Insert org table and it will be automatically converted
  ;; to markdown table
  (my-ensure 'org-table)
  (defun cleanup-org-tables ()
    (save-excursion
      (goto-char (point-min))
      (while (search-forward "-+-" nil t) (replace-match "-|-"))))
  (add-hook 'after-save-hook #'cleanup-org-tables nil 'make-it-local)
  (orgtbl-mode 1) ; enable key bindings
  ;; don't wrap lines because there is table in `markdown-mode'
  (setq truncate-lines t))
(add-hook 'markdown-mode-hook #'my-markdown-mode-hook-setup)
;; }}

(evil-declare-key 'normal markdown-mode-map
  "gh" 'outline-up-heading
  (kbd "TAB") #'markdown-cycle)

(provide 'init-markdown)
;;; init-markdown.el ends here
