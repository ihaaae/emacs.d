;;; init-defaults.el --- Interactive editing defaults  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(autoload 'cmd-rewind-resume "cmd-rewind" "" t)
(autoload 'cmd-rewind-mode "cmd-rewind" "" t)

;; Avoid potential lag:
;; https://emacs.stackexchange.com/questions/28736/emacs-pointcursor-movement-lag/28746
;; `next-line' triggers the `format-mode-line' which triggers `projectile-project-name'
;; I use find-file-in-project instead of projectile. So I don't have this issue.
;; Set `auto-window-vscroll' to nil to avoid triggering `format-mode-line'.
(setq auto-window-vscroll nil)

;; {{ auto save set up
(defvar my-auto-save-exclude-major-mode-list
  nil
  "The major modes where auto-save is disabled.")

(setq auto-save-visited-interval 2)

(defun my-auto-save-visited-predicate ()
  "Predicate to control which buffers are auto-saved."
  (and (buffer-file-name)
       (not (file-remote-p (buffer-file-name)))
       (not (my-file-too-big-p (buffer-file-name)))
       (file-writable-p (buffer-file-name))
       (not (memq major-mode my-auto-save-exclude-major-mode-list))))

(setq auto-save-visited-predicate #'my-auto-save-visited-predicate)
(my-run-with-idle-timer 2 #'auto-save-visited-mode)
;; }}

;; open header file under cursor
(global-set-key (kbd "C-x C-o") 'ffap)

(define-key global-map (kbd "RET") 'newline-and-indent)

(setq-default buffers-menu-max-size 30
              case-fold-search t
              compilation-scroll-output 'first-error
              ediff-split-window-function 'split-window-horizontally
              ediff-window-setup-function 'ediff-setup-windows-plain
              grep-highlight-matches t
              grep-scroll-output t
              indent-tabs-mode nil
              line-spacing 0
              mouse-yank-at-point t
              set-mark-command-repeat-pop t
              tooltip-delay 1.5
              ;; avoid problems with crontab, etc.
              ;; require-final-newline t ; bad idea, could accidentally edit others' code
              truncate-lines nil
              truncate-partial-width-windows nil
              ;; visible-bell has some issue
              ;; @see https://github.com/redguardtoo/mastering-emacs-in-one-year-guide/issues/9#issuecomment-97848938
              visible-bell nil)

;; ;; @see http://www.emacswiki.org/emacs/SavePlace
;; (save-place-mode 1) ; "session.el' has similar functionality

(context-menu-mode 1)
(use-package emacs
  :custom
  ;; Enable context menu. `vertico-multiform-mode' adds a menu in the minibuffer
  ;; to switch display modes.
  ;; Support opening new minibuffers from inside existing minibuffers.
  (enable-recursive-minibuffers t)
  ;; Hide commands in M-x which do not work in the current mode.  Vertico
  ;; commands are hidden in normal buffers. This setting is useful beyond
  ;; Vertico.
  (read-extended-command-predicate #'command-completion-default-include-p)
  ;; Do not allow the cursor in the minibuffer prompt
  (minibuffer-prompt-properties
   '(read-only t cursor-intangible t face minibuffer-prompt)))


(global-set-key (kbd "M-x") 'execute-extended-command)

;; turn on auto-fill-mode, don't use `text-mode-hook' because for some
;; mode (org-mode for example), this will make the exported document
;; ugly!
;; (add-hook 'markdown-mode-hook 'turn-on-auto-fill)
(add-hook 'change-log-mode-hook #'turn-on-auto-fill)
(add-hook 'cc-mode-hook #'turn-on-auto-fill)

;; some project prefer tab, so be it
;; @see http://stackoverflow.com/questions/69934/set-4-space-indent-in-emacs-in-text-mode
(setq-default tab-width 4)

(setq history-delete-duplicates t)

;; NO automatic new line when scrolling down at buffer bottom
(setq next-line-add-newlines nil)

(with-eval-after-load 'time
  ;; If you want to customize time format, read document of `format-time-string'
  ;; and customize `display-time-format'.
  ;; (setq display-time-format "%a %b %e")
  (setq display-time-24hr-format t) ; the date in modeline is English too, magic!
  (setq display-time-day-and-date t))
(my-run-with-idle-timer 2 #'display-time)

(setq system-time-locale "C")

(setq imenu-max-item-length 256)

;; {{ xterm
(defun my-run-after-make-frame-hook (frame)
  "Hook after create new FRAME."
  (select-frame frame)
  (unless window-system
    ;; Mouse in a terminal (Use shift to paste with middle button)
    (xterm-mouse-mode 1)))
(add-hook 'after-make-frame-functions #'my-run-after-make-frame-hook)
;; }}

(transient-mark-mode t)

(my-run-with-idle-timer 2 #'cmd-rewind-mode)

(unless (or my-cygwin-p my-win64-p)
  ;; Takes ages to start Emacs.
  ;; Got error `Socket /tmp/fam-cb/fam- has wrong permissions` in Cygwin ONLY!
  ;; reproduced with Emacs 26.1 and Cygwin upgraded at 2019-02-26
  ;;
  ;; Although win64 is fine. It still slows down generic performance.
  ;; @see https://stackoverflow.com/questions/3589535/why-reload-notification-slow-in-emacs-when-files-are-modified-externally
  ;; So no auto-revert-mode on Windows/Cygwin
  (setq auto-revert-verbose nil)
  (my-run-with-idle-timer 4 #'global-auto-revert-mode))

;; {{ Answer Yes/No automatically when asked by `y-or-n-p'
(defvar my-default-yes-no-answers nil
  "Usage: (setq my-default-yes-no-answers '((t . \"question1\") (t . \"question2\")))).")
(defun my-y-or-n-p-hack (orig-func &rest args)
  "Answer yes or no automatically for some questions with ORIG-FUNC and ARGS."
  (let* ((prompt (car args))
         rlt)
    (cond
     ((and my-default-yes-no-answers
           (listp my-default-yes-no-answers))
      (let* ((i 0) found cand)
        (while (and (setq cand (nth i my-default-yes-no-answers))
                    (not found))
          (when (string-match (cdr cand) prompt)
            (setq found t)
            (setq rlt (car cand)))
          (setq i (1+ i)))
        (unless found (setq rlt (apply orig-func args)))))
     (t
      (setq rlt (apply orig-func args))))
    rlt))
(advice-add 'y-or-n-p :around #'my-y-or-n-p-hack)
;; }}

(provide 'init-defaults)
;;; init-defaults.el ends here
