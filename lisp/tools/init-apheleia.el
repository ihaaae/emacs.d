;;; init-apheleia.el --- Code formatting  -*- lexical-binding: t -*-

;;; Code:

(require-package 'apheleia)
(use-package apheleia
  :config
  (push '(sh-mode . shfmt) apheleia-mode-alist))

(provide 'init-apheleia)
;;; init-apheleia.el ends here
