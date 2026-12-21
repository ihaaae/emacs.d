;;; init-ast-grep.el --- Structural search and rewriting  -*- lexical-binding: t -*-

;;; Code:

(require-package 'ast-grep)
(use-package ast-grep)

(my-comma-leader-def
  "as" 'ast-grep-search
  "ag" 'ast-grep-rewrite)

(provide 'init-ast-grep)
;;; init-ast-grep.el ends here
