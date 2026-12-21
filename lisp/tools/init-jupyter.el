;;; init-jupyter.el --- Jupyter integration  -*- lexical-binding: t -*-

;;; Code:

;; The integration needs additional Linux command-line tools.
(when (or my-linux-p my-wsl-p)
  (require-package 'jupyter))

(provide 'init-jupyter)
;;; init-jupyter.el ends here
