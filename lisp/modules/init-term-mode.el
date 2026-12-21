;;; init-term-mode.el --- terminal setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'vterm)
(require-package 'native-complete)

(autoload 'shellcop-erase-buffer "shellcop" "" t)
(autoload 'shellcop-reset-with-new-command "shellcop" "" t)
(autoload 'shellcop-start "shellcop" "" t)
(autoload 'shellcop-directories-from-z "shellcop")
(autoload 'shellcop-jump-around "shellcop" "" t)
(autoload 'shellcop-search-in-shell-buffer-of-other-window "shellcop" "" t)

(defun my-kill-process-buffer-when-exit (process event)
  "Kill buffer of PROCESS when it's terminated.  EVENT is ignored."
  (ignore event)
  (when (memq (process-status process) '(signal exit))
    (kill-buffer (process-buffer process))))

;; {{ @see https://coredumped.dev/2020/01/04/native-shell-completion-in-emacs/
;; Enable auto-completion in `shell'.
(with-eval-after-load 'shell
  (unless comint-terminfo-terminal (setq comint-terminfo-terminal "dumb"))
  (native-complete-setup-bash))

(defun my-shell-mode-hook-setup ()
  "Set up `shell-mode'."

  ;; analyze error output in shell
  (shellcop-start)

  (setq shellcop-sub-window-has-error-function
        (lambda ()
          (and (eq major-mode 'js2-mode)
               (> (length (js2-errors)) 0))))

  ;; hook `completion-at-point', optional
  (add-hook 'completion-at-point-functions #'native-complete-at-point nil t)

  ;; try to kill buffer when exit shell
  (let* ((proc (get-buffer-process (current-buffer)))
         (shell (file-name-nondirectory (car (process-command proc)))))
    ;; Don't waste time on dumb shell which `shell-write-history-on-exit' is binding to
    (unless (string-match shell-dumb-shell-regexp shell)
      (set-process-sentinel proc #'my-kill-process-buffer-when-exit))))
(add-hook 'shell-mode-hook #'my-shell-mode-hook-setup)
;; }}

;; {{ @see http://emacs-journey.blogspot.com.au/2012/06/improving-ansi-term.html
(advice-add 'term-sentinel :after #'my-kill-process-buffer-when-exit)

;; always use bash
(defvar my-term-program "/bin/bash")
;; }}

(defun my-shell-history ()
  "Browse shell history with current input as initial filter."
  (interactive)
  (let* ((current-input (my-comint-current-input))
         (history-list (ring-elements comint-input-ring))
         ;; use current non-empty input as filter
         (initial-filter (when (and current-input
                                    (not (string= current-input "")))
                           current-input))
         ;; filter history
         (filtered-history (if initial-filter
                               (seq-filter (lambda (cmd)
                                             (string-match-p
                                              (regexp-quote initial-filter)
                                              cmd))
                                           history-list)
                             history-list))
         selected)

    ;; clear current input
    (when current-input
      (my-comint-kill-current-input))

    ;; use completing-read to select
    (setq selected
          (completing-read
           (format "Shell history%s: "
                   (if initial-filter
                       (format " (filter: %s)" initial-filter)
                     ""))
           filtered-history
           nil                    ; predicate
           t                      ; require-match
           nil                    ; initial-input
           'shell-history-ring    ; history variable (built-in)
           (car filtered-history))) ; default value

    ;; insert selected command
    (when (and selected (not (string= selected "")))
      (insert selected))))

;; {{ comint-mode
(with-eval-after-load 'comint
  ;; Don't echo passwords when communicating with interactive programs:
  ;; Github prompt is like "Password for 'https://user@github.com/':"
  (setq comint-password-prompt-regexp
        (format "%s\\|^ *Password for .*: *$" comint-password-prompt-regexp))
  (add-hook 'comint-output-filter-functions 'comint-watch-for-password-prompt))

(defun my-comint-mode-hook-setup ()
  "Set up embedded shells."
  (local-set-key (kbd "C-c C-l") #'eacl-complete-line-from-buffer)
  ;; look up shell command history
  (local-set-key (kbd "M-n") #'my-shell-history)
  ;; Don't show trailing whitespace in REPL.
  (local-set-key (kbd "M-;") #'comment-dwim))
(add-hook 'comint-mode-hook #'my-comint-mode-hook-setup)
;; }}

(defun my-switch-to-builtin-shell ()
  "Switch to builtin shell.
If the shell is already opened in some buffer, switch to that buffer."
  (interactive)
  (let* ((buf-name (if my-win64-p "*shell*" "*ansi-term*"))
         (buf (get-buffer buf-name))
         (wins (window-list))
         current-frame-p)

    (cond
     ;; A shell buffer is already opened
     ((buffer-live-p buf)
      (dolist (win wins)
        (when (string= (buffer-name (window-buffer win)) buf-name)
          (when (window-live-p win)
            (setq current-frame-p t)
            (select-window win))))
      (unless current-frame-p
        (switch-to-buffer buf)))
     ;; Windows
     (my-win64-p
      (shell))
     ;; Linux
     (t
      (ansi-term my-term-program)))))

;; my screen is tiny, so I use minimum eshell prompt
(with-eval-after-load 'eshell
  (setq eshell-prompt-function
        (lambda ()
          (concat (getenv "USER") " $ "))))

(defun my-insert-bash-history ()
  "Yank the bash history."
  (interactive)
  (let* ((collection (nreverse (my-read-lines (file-truename "~/.bash_history"))))
         (val (completing-read "Bash history: " collection)))
    (unless (string-empty-p val)
      (kill-new val)
      (message "%s => kill-ring" val)
      (insert val))))

(with-eval-after-load 'shellcop
  (setq shellcop-string-search-function 'consult-line))

(defun my-switch-to-shell ()
  "Switch to built in or 3rd party shell."
  (interactive)
  (cond
   ((display-graphic-p)
    (my-switch-to-builtin-shell))
   (t
    (suspend-frame))))

(global-set-key (kbd "C-x C-z") #'my-switch-to-shell)

(defun my-comint-current-input-region ()
  "Region of current shell input."
  (cons (process-mark (get-buffer-process (current-buffer)))
        (line-end-position)))

(defun my-comint-kill-current-input ()
  "Kill current input in shell."
  (interactive)
  (let* ((region (my-comint-current-input-region)))
    (kill-region (car region) (cdr region))))

(defun my-comint-current-input ()
  "Get current input in shell."
  (let* ((region (my-comint-current-input-region)))
    (string-trim (buffer-substring-no-properties (car region) (cdr region)))))

(my-comma-leader-def
  "xz" 'my-switch-to-shell
  "em" 'shellcop-erase-buffer
  "sf" 'shellcop-search-in-shell-buffer-of-other-window)

(provide 'init-term-mode)
;;; init-term-mode.el ends here
