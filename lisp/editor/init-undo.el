;;; init-undo.el --- Undo history and navigation  -*- lexical-binding: t -*-

;;; Code:

(require-package 'undo-fu)
(require-package 'undo-tree)
(autoload 'vundo "vundo" nil t)

(setq undo-limit 8000000
      undo-strong-limit 12000000
      undo-outer-limit 48000000)

;; Keep Evil on native undo history while using undo-fu for individual steps.
(setq evil-undo-system 'undo-redo)
(define-key evil-normal-state-map "u" #'undo-fu-only-undo)
(define-key evil-normal-state-map (kbd "C-r") #'undo-fu-only-redo)
(define-key evil-normal-state-map "U" #'undo-fu-only-redo)
(my-comma-leader-def "su" 'vundo)

(provide 'init-undo)
;;; init-undo.el ends here
