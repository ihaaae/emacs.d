;;; init-browser.el --- internal browser  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'eww-lnum)

(defvar my-browser-search-keyword nil "Searches keyword.")

(defun my-browser-guess-keyword ()
  "Guess keyword to search."
  (my-ensure 'url-util)
  (let* ((keyword (my-use-selected-string-or-ask "Enter keyword:"))
         (encoded-keyword (url-hexify-string (setq my-browser-search-keyword keyword))))
    encoded-keyword))

                                        ; {{ Search using external browser
(setq browse-url-generic-program
      (cond
       (my-macos-p ; mac
        "open")
       (my-linux-p ; linux or unix
        "xdg-open")
       (t
        ;; Windows: use default browser
        "start")))

;; use external browser to open url if possible
(setq browse-url-browser-function #'browse-url-generic)

;; use external browser to search programming stuff
(defun my-browser-hacker-search ()
  "Search on all programming related sites in external browser."
  (interactive)
  (let ((keyword (my-browser-guess-keyword)))
    ;; google
    (browse-url-generic (concat "https://www.duckduckgo.com/?q=%22"
                                keyword
                                "%22"
                                (if buffer-file-name
									(concat "+filetype%3A" (file-name-extension buffer-file-name))
								  "")))
    ;; stackoverflow.com
    (browse-url-generic (concat "https://www.duckduckgo.com/?q="
                                keyword
                                "+site:stackoverflow.com"))))
;; }}

(defun my-browser-open-link-or-image-or-url ()
  "Opens current link or image or current page's uri in other browser."
  (interactive)
  (let (url)
    (when (memq major-mode '(eww-mode gnus-article-mode))
      (setq url (get-text-property (point) 'shr-url))
      (when (or (not url) (string= url "buffer://"))
        (setq url (eww-current-url))))
    (browse-url-generic (if url url (car (browse-url-interactive-arg "URL: "))))))

(defun my-browser-open-with-media-player ()
  "Open the media file embedded."
  (interactive)
  (when (memq major-mode '(eww-mode gnus-article-mode))
    (let ((url (get-text-property (point) 'shr-url))
          cmd
          str)
      (unless url
        (save-excursion
          (goto-char (point-min))
          (when (string-match "^Archived-at: <?\\([^ <>]*\\)>?" (setq str (my-buffer-str)))
            (setq url (match-string 1 str)))))
      (my-ensure 'url-util)
      ;; cache 2M data and don't block UI
      (setq cmd (format "%s -cache 2048 %s &" (my-guess-media-player-path) url))
      (when (string= url "buffer://")
        (setq cmd (my-guess-image-viewer-path url t)))
      (if url (shell-command cmd)))))

(with-eval-after-load 'eww
  (define-key eww-mode-map (kbd "f") #'eww-lnum-follow)
  (define-key eww-mode-map (kbd "f") #'eww-lnum-universal))

(my-semicolon-leader-def "gh" 'my-browser-hacker-search)

(defun my-browse-file (file)
  "Browse FILE using the configured browser."
  (when (and file (file-exists-p file))
    (browse-url-of-file file)))

(defun my-browse-current-file ()
  "Browse current file."
  (interactive)
  (my-browse-file buffer-file-name))

(defun my-browse-current-file-as-html ()
  "Browse current file as html."
  (interactive)
  (cond
   ((or (not buffer-file-name)
        (not (file-exists-p buffer-file-name))
        (not (string-match "html?$" buffer-file-name)))
    (let* ((file (make-temp-file "my-browse-file-" nil ".html")))
      (my-write-to-file (format "<html><body>%s</body></html>" (buffer-string)) file)
      (my-browse-file file)
      (my-run-with-idle-timer 4 (lambda () (delete-file file)))))
   (t
    (my-browse-file buffer-file-name))))

(provide 'init-browser)
;;; init-browser.el ends here
