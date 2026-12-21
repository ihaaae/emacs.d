;;; init-science.el --- Science configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'sage-shell-mode)

(with-eval-after-load 'sage-shell-mode
  (setq sage-shell:input-history-cache-file "~/data/sage_history")
  (add-hook 'sage-shell-after-prompt-hook #'sage-shell-view-mode))

(provide 'init-science)
;;; init-science.el ends here
