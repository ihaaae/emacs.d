;;; init-environment.el --- Startup environment  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'exec-path-from-shell)

;; @see https://www.reddit.com/r/emacs/comments/988paa/emacs_on_windows_seems_lagging/
;; speed up font rendering for special characters
(setq inhibit-compacting-font-caches t)

;; {{ Write backup files to its own directory
;; @see https://www.gnu.org/software/emacs/manual/html_node/tramp/Auto_002dsave-and-Backup.html
(setq backup-enable-predicate
      (lambda (file-name)
        (and (normal-backup-enable-predicate file-name)
             (not (my-binary-file-p file-name)))))

(let* ((backup-dir (expand-file-name "~/.backups")))
  (unless (file-exists-p backup-dir) (make-directory backup-dir))
  (setq backup-by-copying t ; don't clobber symlinks
        backup-directory-alist (list (cons "." backup-dir))
        delete-old-versions t
        version-control t  ;use versioned backups
        kept-new-versions 8
        kept-old-versions 4))
;; }}

(with-eval-after-load 'tramp
  (setq tramp-backup-directory-alist backup-directory-alist)
  (push (cons tramp-file-name-regexp nil) backup-directory-alist)
  ;; @see https://github.com/syl20bnr/spacemacs/issues/1921
  ;; If you tramp is hanging, you can uncomment below line.
  ;; (setq tramp-ssh-controlmaster-options "-o ControlMaster=auto -o ControlPath='tramp.%%C' -o ControlPersist=no")
  (setq tramp-chunksize 8192))


;; {{ GUI frames
;; Suppress GUI features
(setq use-file-dialog nil)
(setq use-dialog-box nil)
(setq inhibit-startup-screen t)
(setq inhibit-startup-echo-area-message t)

;; Show a marker in the left fringe for lines not in the buffer
(setq indicate-empty-lines t)
;; }}


;; Nicer naming of buffers for files with identical names
(with-eval-after-load 'uniquify
  (setq uniquify-buffer-name-style 'reverse)
  (setq uniquify-separator " • ")
  (setq uniquify-after-kill-buffer-p t)
  (setq uniquify-ignore-buffers-re "^\\*"))

(defun my-switch-to-previous-buffer ()
  "Switch to previous buffer."
  (interactive)
  (switch-to-buffer nil))

(global-set-key (kbd "C-x C-m") 'execute-extended-command)

(defun my-save-current-buffer ()
  "Save current buffer (Dired, Grep, ...) to re-use in the future."
  (interactive)
  (let* ((file (read-file-name "Save buffer to file (its extension must be \"el\"): "))
         (content (buffer-string))
         (can-save-p t)
         (header (format "-*- mode:%s; default-directory: \"%s\" -*-\n"
                         (replace-regexp-in-string "-mode" "" (format "%s" major-mode))
                         default-directory)))
    (when file
      ;; double check file name extension
      (unless (equal (file-name-extension file) "el")
        (setq file (concat (file-name-base file) ".el")))

      (when (file-exists-p file)
        (setq can-save-p
              (yes-or-no-p (format "File %s exists.  Override it?" file))))
      (when can-save-p
        (with-temp-buffer
          (insert header)
          (insert content)
          ;; write buffer content into file
          (write-region (point-min) (point-max) file))))))

(with-eval-after-load 'paren
  ;; better performance
  (setq show-paren-delay 0.5))

;; {{ Make emacs know ssh-agent
(unless my-win64-p
  ;; package exec-path-from-shell uses some Linux only cli tool
  (my-run-with-idle-timer 2
                          (lambda ()
                            (my-ensure 'exec-path-from-shell)
                            (setq exec-path-from-shell-check-startup-files nil)
                            (setq exec-path-from-shell-arguments nil)
                            (dolist (var '("SSH_AUTH_SOCK" "SSH_AGENT_PID" "GPG_AGENT_INFO" "LANG" "LC_CTYPE" "NIX_SSL_CERT_FILE" "NIX_PATH"))
                              (add-to-list 'exec-path-from-shell-variables var))
                            (exec-path-from-shell-initialize))))

;; }}

;; workaround gnupg 2.4 bug
;; @see https://emacs-china.org/t/gnupg-2-4-1-easypg/25264/7
(fset 'epg-wait-for-status 'ignore)

(with-eval-after-load 'ffap
  ;; @see https://www.reddit.com/r/emacs/comments/1gjlv1z/why_is_emacs_grep_command_pinging_external_servers/
  ;; better performance and security
  (setq ffap-machine-p-known 'reject))

(defun my-ssh-agent-setup ()
  "Help emacsclient to find ssh-agent setup."
  (when (and (not (getenv "SSH_AGENT_PID"))
             (file-exists-p "~/.ssh/environment"))
    (let* ((str (with-temp-buffer
                  (insert-file-contents "~/.ssh/environment")
                  (buffer-string))))
      (when (string-match "SSH_AGENT_PID=\\([^ ;]+\\);" str)
        (setenv "SSH_AGENT_PID" (match-string 1 str)))
      (when (string-match "SSH_AUTH_SOCK=\\([^ ;]+\\);" str)
        (setenv "SSH_AUTH_SOCK" (match-string 1 str))))))

(defun my-toggle-env-http-proxy ()
  "Set/unset the environment variable http_proxy used by browser."
  (interactive)
  (let* ((proxy "http://127.0.0.1:8000"))
    (cond
     ((string= (getenv "http_proxy") proxy)
      (setenv "http_proxy" nil)
      (message "env http_proxy is empty now"))
     (t
      (setenv "http_proxy" proxy)
      (message "env http_proxy is %s now" proxy)))))

;; {{ easygpg setup
;; @see http://www.emacswiki.org/emacs/EasyPG#toc4
(with-eval-after-load 'epg
  (defun my-epg--start-hack (orig-func &rest args)
    "Make `epg--start' not able to find gpg-agent."
    (let ((agent (getenv "GPG_AGENT_INFO")))
      (unwind-protect
          (progn
            (setenv "GPG_AGENT_INFO" nil)
            (apply orig-func args))
        (setenv "GPG_AGENT_INFO" agent))))
  (advice-add 'epg--start :around #'my-epg--start-hack)

  (unless (string-match "^gpg (GnuPG) 1.4"
                        (shell-command-to-string (format "%s --version" epg-gpg-program)))

    ;; "apt-get install pinentry-tty" if using emacs-nox
    ;; Create `~/.gnupg/gpg-agent.conf' which has one line
    ;; "pinentry-program /usr/bin/pinentry-curses"
    ;; OR "pinentry-program /usr/bin/pinentry-tty"
    ;; OR "pinentry-program /usr/bin/pinentry-w32"
    (setq epa-pinentry-mode 'loopback)))
;; }}

(provide 'init-environment)

;; Local Variables:
;; byte-compile-warnings: (not free-vars)
;; End:

;;; init-environment.el ends here
