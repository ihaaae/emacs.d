;; -*- coding: utf-8; lexical-binding: t; -*-

;;; Code:

(let ((minver "30.1"))
  (when (version< emacs-version minver)
    (error "Emacs v%s or higher is required" minver)))

(setq user-init-file (or load-file-name (buffer-file-name)))
(setq user-emacs-directory (file-name-directory user-init-file))

(defvar my-debug nil "Enable debug mode.")

(defconst my-wsl-p (and (eq system-type 'gnu/linux)
                        (or (executable-find "powershell.exe")
                            (executable-find "clip.exe")
                            (file-exists-p "/proc/sys/fs/binfmt_misc/WSLInterop"))))
(defconst my-cygwin-p (eq system-type 'cygwin))
(defconst my-macos-p (eq system-type 'darwin))
(defconst my-win64-p (eq system-type 'windows-nt))
(defconst my-linux-p (or (eq system-type 'gnu/linux) (eq system-type 'linux)))
(defconst my-emacs31-p (>= emacs-major-version 31))

;; don't GC during startup to save time
(unless (bound-and-true-p my-computer-has-smaller-memory-p)
  (setq gc-cons-percentage 0.6)
  (setq gc-cons-threshold most-positive-fixnum))

;; {{ emergency security fix
;; https://bugs.debian.org/766397
(with-eval-after-load 'enriched
  (defun enriched-decode-display-prop (start end &optional param)
    (list start end)))
;; }}

(defconst my-emacs-d (file-name-as-directory user-emacs-directory)
  "Directory of emacs.d.")

(defconst my-site-lisp-dir (concat my-emacs-d "site-lisp")
  "Directory of site-lisp.")

(defconst my-lisp-dir (concat my-emacs-d "lisp")
  "Directory of personal configuration.")

(dolist (dir '("core" "modules"))
  (add-to-list 'load-path (expand-file-name dir my-lisp-dir)))

;; Light weight mode, fewer packages are used.
(defconst my-lightweight-mode-p (bound-and-true-p startup-now)
  "Test if it's in light weight mode.")

;; @see https://www.reddit.com/r/emacs/comments/4q4ixw/how_to_forbid_emacs_to_touch_configuration_files/
;; See `custom-file' for details.
(setq custom-file (expand-file-name "custom-set-variables.el" my-emacs-d))
(load custom-file t t)

(defun require-init (pkg &optional maybe-disabled)
  "Load PKG unless MAYBE-DISABLED and running in lightweight mode."
  (when (or (not maybe-disabled)
            (not my-lightweight-mode-p))
    (require pkg)))

(defun my-add-subdirs-to-load-path (lisp-dir)
  "Add sub-directories under LISP-DIR into `load-path'."
  (let* ((default-directory lisp-dir))
    (setq load-path
          (append
           (delq nil
                 (mapcar (lambda (dir)
                           (unless (string-match "^\\." dir)
                             (expand-file-name dir)))
                         (directory-files lisp-dir)))
           load-path))))

;; @see https://www.reddit.com/r/emacs/comments/3kqt6e/2_easy_little_known_steps_to_speed_up_emacs_start/
;; Normally file-name-handler-alist is set to
;; (("\\`/[^/]*\\'" . tramp-completion-file-name-handler)
;; ("\\`/[^/|:][^/|]*:" . tramp-file-name-handler)
;; ("\\`/:" . file-name-non-special))
;; Which means on every .el and .elc file loaded during start up, it has to runs those regexps against the filename.
(let ((file-name-handler-alist nil))

  ;; Startup infrastructure.  A second argument of t skips the module in Ediff.
  (require-init 'init-utils)
  (require-init 'init-elpa)
  (my-add-subdirs-to-load-path (file-name-as-directory my-site-lisp-dir))
  (require-init 'init-environment)

  ;; Set up the shared editing commands and prefixes before binding module keys.
  (require-init 'init-modeline)
  (require-init 'init-theme)
  (require-init 'init-clipboard)
  (require-init 'init-evil)
  (require-init 'init-leader)
  (require-init 'init-linum-mode)
  (require-init 'init-keyfreq t)
  (require-init 'init-defaults t)
  (require-init 'init-windows)
  (require-init 'init-shackle t)
  (require-init 'init-editing)
  (require-init 'init-search)
  (require-init 'init-project)
  (require-init 'init-spelling t)
  (require-init 'init-company)
  (require-init 'init-completing-read)
  (require-init 'init-yasnippet)
  (require-init 'init-chinese t)
  (require-init 'init-ibuffer t)
  (require-init 'init-bookmark)
  (require-init 'init-session t)
  (require-init 'init-help t)
  (require-init 'init-writing t)

  ;; Languages and file formats.  Register specific modes after general ones.
  (require-init 'init-file-type)
  (require-init 'init-web t)
  (require-init 'init-javascript t)
  (require-init 'init-markdown t)
  (require-init 'init-science t)
  (require-init 'init-org t)
  (require-init 'init-python t)
  (require-init 'init-lisp t)
  (require-init 'init-cc-mode t)
  (require-init 'init-lua t)
  (require-init 'init-subtitles t)

  ;; Development tools and file management.
  (require-init 'init-term-mode t)
  (require-init 'init-compile t)
  (require-init 'init-programming t)
  (require-init 'init-debug t)
  (require-init 'init-ai t)
  (require-init 'init-dired t)
  (require-init 'init-git)

  ;; Optional applications.
  (require-init 'init-dictionary t)
  (require-init 'init-pomodoro t)
  (require-init 'init-epub t)

  ;; Uncomment a line and restart to enable the application.
  ;; (require-init 'init-emms t)
  ;; (require-init 'init-browser t)
  ;; (require-init 'init-contacts t)
  ;; (require-init 'init-gnus t)
  ;; (when (and (featurep 'init-gnus) (featurep 'init-browser)) (require-init 'init-rss t))
  ;; (require-init 'init-pdf t)
  ;; (require-init 'init-httpd t)
  ;; (require-init 'init-calendar t)
  ;; (require-init 'init-pulseaudio-control t)
  ;; (require-init 'init-qrencode t)
  ;; (require-init 'init-chirp t)

  ;; Build the shared menu from the enabled modules.
  (require-init 'init-hydra)

  ;; ediff configuration should be last so it can override
  ;; the key bindings in previous configuration
  (when my-lightweight-mode-p
    (require-init 'init-ediff))

  (unless my-lightweight-mode-p
    ;; my personal setup, other major-mode specific setup need it.
    ;; It's dependent on *.el in `my-site-lisp-dir'
    (my-run-with-idle-timer 1 (lambda () (load (expand-file-name "~/.custom.el") t nil)))))

;; @see https://www.reddit.com/r/emacs/comments/55ork0/is_emacs_251_noticeably_slower_than_245_on_windows/
;; Emacs 25 does gc too frequently
;; (setq garbage-collection-messages t) ; for debug
(defun my-cleanup-gc ()
  "Clean up gc."
  (setq gc-cons-threshold  (* 64 1024 1024)) ; 64M
  (setq gc-cons-percentage 0.1) ; original value
  (garbage-collect))

(run-with-idle-timer 4 nil #'my-cleanup-gc)

(defun my-report-startup-time ()
  "Report Emacs startup time."
  (message "*** Emacs loaded in %.2f seconds with %d garbage collections."
           (float-time (time-subtract after-init-time before-init-time))
           gcs-done))
(add-hook 'after-init-hook #'my-report-startup-time)

(put 'erase-buffer 'disabled nil)
(provide 'init)
;;; init.el ends here
;;; Local Variables:
;;; no-byte-compile: t
;;; End:
