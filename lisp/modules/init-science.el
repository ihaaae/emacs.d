;;; init-science.el --- Science configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'sage-shell-mode)
(require-package 'ob-sagemath)

(when (or my-linux-p my-wsl-p)
  ;; extra linux cli tools are required
  (require-package 'jupyter))

;; executing sage in org babel
(with-eval-after-load 'ob-sagemath
  ;; Ob-sagemath supports only evaluating with a session.
  (setq org-babel-default-header-args:sage '((:session . t)
                                             (:results . "drawer")))
  (setq sage-shell:input-history-cache-file "~/data/sage_history")
  (add-hook 'sage-shell-after-prompt-hook #'sage-shell-view-mode))

(provide 'init-science)
;;; init-science.el ends here
