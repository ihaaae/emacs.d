;;; init-yaml.el --- YAML editing and navigation  -*- lexical-binding: t -*-

;;; Code:

(require-package 'yaml-mode)
(with-eval-after-load 'yaml-mode
  (setq yaml-imenu-generic-expression
        '((nil  "^\\(:?[0-9a-zA-Z_-]+\\):" 1)
          (nil  "^ *\\([A-Z][0-9A-Z_-]+\\):" 1))))

(provide 'init-yaml)
;;; init-yaml.el ends here
