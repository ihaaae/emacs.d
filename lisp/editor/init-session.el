;;; init-session.el --- Session configuration  -*- lexical-binding: t -*-

;;; Code:

(autoload 'session-jump-to-last-change "session" "" t)
(autoload 'session-initialize "session" "" t)

;; {{ https://www.emacswiki.org/emacs/EmacsSession better than "desktop.el" or "savehist".
;; Any global variable matching `session-globals-regexp' is saved *automatically*.
(setq session-save-file (expand-file-name (concat my-emacs-d ".session")))
(setq session-save-file-coding-system 'utf-8)
(setq session-globals-max-size 2048)
;; can store 8Mb string
(setq session-globals-max-string (* 8 1024 1024))
(setq session-globals-include '(kill-ring
                                (session-file-alist 100 t)
                                my-dired-commands-history
                                file-name-history
                                search-ring
                                regexp-search-ring))
(setq session-initialize '(de-saveplace session places)) ; don't restore keys and menus
(add-hook 'after-init-hook #'session-initialize)
;; }}

(provide 'init-session)
;;; init-session.el ends here
