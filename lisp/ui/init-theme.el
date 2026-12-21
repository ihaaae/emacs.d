;;; init-theme.el --- color theme  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'color-theme)

(defvar my-color-themes
  '(afternoon-theme
    alect-themes
    color-theme-sanityinc-solarized
    color-theme-sanityinc-tomorrow
    darktooth-theme
    doom-themes
    dracula-theme
    gotham-theme
    gruber-darker-theme
    gruvbox-theme
    inkpot-theme
    kaolin-themes
    leuven-theme
    material-theme
    modus-themes
    organic-green-theme
    solarized-theme
    spacemacs-theme
    subatomic-theme
    tangotango-theme
    tao-theme)
  "Color themes for this setup.")


;; speed up CI
(unless my-disable-idle-timer
  ;; most popular 100 themes
  (dolist (theme my-color-themes)
    (require-package theme)))

;; }}

(defvar my-favorite-color-themes nil "My favorite color themes.")

;; someone mentioned that blink cursor could slow Emacs24.4
;; I couldn't care less about cursor, so turn it off explicitly
;; https://github.com/redguardtoo/emacs.d/issues/208
;; but somebody mentioned that blink cursor is needed in dark theme
;; so it should not be turned off by default
;; (blink-cursor-mode -1)

(defun my-pickup-random-color-theme (themes)
  "Pickup random color theme from THEMES."
  (unless (null themes)
    (let* ((theme (nth (random (length themes)) themes)))
      (mapc #'disable-theme custom-enabled-themes)
      (load-theme theme t)
      (message "Color theme [%s] loaded." theme))))

;; random color theme
(defun my-random-favorite-color-theme (&optional any-theme)
  "Random color theme.  If ANY-THEME is t, pick one from `(custom-available-themes)'."
  (interactive "P")
  (my-pickup-random-color-theme (if any-theme (custom-available-themes)
                                  (or my-favorite-color-themes (custom-available-themes))) ))

(defun my-current-theme ()
  "Show current theme."
  (interactive)
  (message "%S" custom-enabled-themes))

(defun my-theme-packages(packages)
  "Get themes from PACKAGES."
  (let* ((sorted-packages (sort (copy-sequence packages)
                                (lambda (a b)
                                  (> (cdr a) (cdr b)))))
         rlt
         (topNum 110)
         (i 0))
    (dolist (p sorted-packages)
      (let* ((name (symbol-name (car p))))
        (when (and (< i topNum)
                   (string-match "-themes?$" name)
                   (not (member name '("color-theme"
                                       "smart-mode-line-powerline-theme"))))
          (push name rlt)
          (setq i (1+ i)))))
    rlt))

(defun my-insert-popular-theme-name ()
  "Insert names of popular theme."
  (interactive)
  (let* (pkgs
         (old-names (when (region-active-p)
                      (mapcar 'string-trim
                              (split-string (my-selected-str) "\n"))))
         names)

    ;; get package download counts
    (let ((buffer
           (url-retrieve-synchronously
            "https://melpa.org/download_counts.json" t t 30)))
      (if (not (buffer-live-p buffer))
          (message "Failed to retrieve MELPA download counts.")
        (unwind-protect
            (with-current-buffer buffer
              (goto-char (point-min))
              (search-forward "{")
              (backward-char)
              (setq pkgs (json-read)))
          (kill-buffer buffer))))

    (when (and pkgs
               (setq names (nconc (my-theme-packages pkgs) old-names)))
      (setq names (delete-dups (sort names 'string<)))
      (my-delete-selected-region)
      ;; insert theme package names
      (insert (mapconcat 'identity names "\n")))))

(defvar my-enable-startup-color-theme-p nil
  "Enable color theme during Emacs startup.")

;; load color theme
(my-run-with-idle-timer 1 (lambda ()
                            (when my-enable-startup-color-theme-p
                              (my-random-favorite-color-theme))))

(defun my-load-theme ()
  "Load color theme."
  (interactive)
  (let* ((selected (completing-read "Load custom theme: "
                                    (mapcar #'symbol-name (custom-available-themes)))))
    (unless (string-empty-p selected)
      (condition-case nil
          (progn
            (mapc #'disable-theme custom-enabled-themes)
            (load-theme (intern selected) t)
            (when (fboundp 'powerline-reset)
              (powerline-reset)))
        (error "Problem loading theme %s" selected)))))

(provide 'init-theme)
;;; init-theme.el ends here
