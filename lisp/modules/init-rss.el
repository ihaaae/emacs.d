;;; init-rss.el --- Rss configuration  -*- lexical-binding: t -*-

;;; Code:

(defun my-browser-subject-to-target-filename ()
  "Get target file name from rss reader in Gnus."
  (let (rlt str)
    (save-excursion
      (goto-char (point-min))
      ;; first line in email could be some hidden line containing NO to field
      (setq str (my-buffer-str)))
    ;; (message "str=%s" str)
    (if (string-match "^Subject: \\(.+\\)" str)
        (setq rlt (match-string 1 str)))
    ;; clean the timestamp at the end of subject
    (setq rlt (replace-regexp-in-string "[ 0-9_.'/-]+$" "" rlt))
    (setq rlt (replace-regexp-in-string "'s " " " rlt))
    (setq rlt (replace-regexp-in-string "[ ,_'/-]+" "-" rlt))
    rlt))

(defun my-browser-download-rss-stream ()
  "Download rss stream."
  (interactive)
  (when (memq major-mode '(eww-mode gnus-article-mode))
    (let* ((url (get-text-property (point) 'shr-url))
           cmd)
      (cond
       ((or (not url) (string= url "buffer://"))
        (message "This link is not video/audio stream."))
       (t
        (setq cmd (format "curl -L %s > %s.%s"  url (my-browser-subject-to-target-filename) (file-name-extension url)))
        (kill-new cmd)
        (my-pclip cmd)
        (message "%s => clipboard/kill-ring" cmd))))))

(provide 'init-rss)
;;; init-rss.el ends here
