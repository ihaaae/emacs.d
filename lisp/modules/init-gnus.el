;;; init-gnus.el --- Gnus (email client)  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(autoload 'dianyou-group-make-nnir-group "dianyou" "" t)
(autoload 'dianyou-summary-extract-email-address "dianyou" "" t)
(autoload 'dianyou-switch-gnus-buffer "dianyou" "" t)
(autoload 'dianyou-insert-email-address-from-received-mails "dianyou" "" t)
(autoload 'dianyou-paste-image-from-clipboard "dianyou" "" t)

(defun my-gnus-group-list-subscribed-groups ()
  "List all subscribed groups with or without un-read messages."
  (interactive)
  (gnus-group-list-all-groups 5))

;; gnus+davmail bug, so I have to use pop3 for davmail
;; http://permalink.gmane.org/gmane.emacs.gnus.general/83301
;; but deleting all the mails on server is crazy
(setq pop3-leave-mail-on-server t)

(add-hook 'gnus-group-mode-hook
          ;; list all the subscribed groups even they contain zero un-read messages
          (lambda () (local-set-key "o" 'my-gnus-group-list-subscribed-groups )))

(defun my-use-gmail-smtp-server ()
  "Use Gmail SMTP server."
  (interactive)
  (setq smtpmail-default-smtp-server "smtp.gmail.com")
  (setq smtpmail-smtp-service 587))

(defun my-use-hotmail-smtp-server ()
  "Use hotmail SMTP server."
  (interactive)
  (setq smtpmail-default-smtp-server "smtp.office365.com")
  (setq smtpmail-smtp-service 587))

(setq message-send-mail-function 'smtpmail-send-it)
;; feel free to override this smtp set up in "~/.custom.el" or "~/.gnus.el"
(my-use-hotmail-smtp-server)

;; Ignore certificate hostname.
(setq starttls-extra-arguments '("--insecure"))

(defun message-select-forwarded-email-tags ()
  "Select the <#mml-or-what-ever> tags in `message-mode'."
  (interactive)
  (let (rlt)
    (when (search-forward "<#")
      (push-mark (point) t t)
      (goto-char (point-max))
      (search-backward ">")
      (forward-char)
      (setq rlt t))
    rlt))

(defun message-copy-select-forwarded-email-tags ()
  "Copy the <#mml-or-what-ever> tags in `message-mode'."
  (interactive)
  (save-excursion
    (cond
     ((message-select-forwarded-email-tags)
      (copy-region-as-kill (region-beginning) (region-end))
      (message "forwarded email tags copied!"))
     (t (message "NO forwarded email tags found!")))))

;; {{ show email sent by `git send-email' in gnus
(with-eval-after-load 'gnus
  ;; @see http://www.fnal.gov/docs/products/emacs/emacs/gnus_3.html#SEC60
  ;; QUOTED: If you are using an unthreaded display for some strange reason ...
  ;; Yes, when I search email in IMAP folder, emails are not threaded
  (setq gnus-article-sort-functions
        '((not gnus-article-sort-by-date)
          (not gnus-article-sort-by-number)))
  (local-require 'gnus-article-treat-patch)
  (setq gnus-article-patch-conditions
        '( "^@@ -[0-9]+,[0-9]+ \\+[0-9]+,[0-9]+ @@" )))
;; }}

;; {{ check attachments
(defun my-message-current-line-cited-p ()
  "Indicate whether the line at point is a cited line."
  (save-match-data
    (string-match (concat "^" message-cite-prefix-regexp)
                  (buffer-substring (line-beginning-position) (line-end-position)))))

(defun my-message-says-attachment-p ()
  "Return t if the message suggests there can be an attachment."
  (save-excursion
    (goto-char (point-min))
    (save-match-data
      (let* (search-result)
        (while
            (and (setq search-result (re-search-forward "\\(attach\\|pdf\\|file\\|screen ?shot\\)" nil t))
                 (my-message-current-line-cited-p)))
        search-result))))

(defun my-message-has-attachment-p ()
  "Return t if an attachment is already attached to the message."
  (save-excursion
    (goto-char (point-min))
    (save-match-data
      (re-search-forward "<#part" nil t))))

(defun my-message-pre-send-check-attachment ()
  "Check attachment before send mail."
  (when (and (my-message-says-attachment-p)
             (not (my-message-has-attachment-p)))
    (unless
        (y-or-n-p "The message suggests that you may want to attach something, but no attachment is found.  Send anyway?")
      (error "It seems that an attachment is needed, but none was found.  Aborting sending!"))))
(add-hook 'message-send-hook #'my-message-pre-send-check-attachment)
;; }}

(defun my-yas-get-first-name-from-to-field ()
  "Get first name from email's to field."
  (let ((rlt "AGENT_NAME") str)
    (save-excursion
      (goto-char (point-min))
      ;; first line in email could be some hidden line containing NO to field
      (setq str (my-buffer-str)))
    ;; (message "str=%s" str)
    (if (string-match "^To: \"?\\([a-zA-Z]+\\)" str)
        (setq rlt (capitalize (match-string 1 str))))
    ;; (message "rlt=%s" rlt)
    rlt))

(with-eval-after-load 'init-org
  (autoload 'org-mime-htmlize "org-mime" nil t)
  (autoload 'org-mime-edit-mail-in-org-mode "org-mime" nil t)
  (autoload 'org-mime-revert-to-plain-text-mail "org-mime" nil t)
  (autoload 'org-mime-org-buffer-htmlize "org-mime" nil t)
  (autoload 'org-mime-org-subtree-htmlize "org-mime" nil t)

  ;; {{ @see http://orgmode.org/worg/org-contrib/org-mime.html
  (with-eval-after-load 'org-mime
    (setq org-mime-export-options '(:section-numbers nil :with-author nil :with-toc nil))
    (defun org-mime-html-hook-setup ()
      (org-mime-change-element-style "pre"
                                     "color:#E6E1DC; background-color:#232323; padding:0.5em;")
      (org-mime-change-element-style "blockquote"
                                     "border-left: 2px solid gray; padding-left: 4px;"))
    (add-hook 'org-mime-html-hook 'org-mime-html-hook-setup))
  ;; }}

  (add-hook 'org-mode-hook
            (lambda ()
              (unless (my-buffer-file-temp-p)
                (local-set-key (kbd "C-c M-o") #'org-mime-org-buffer-htmlize)))))

(with-eval-after-load 'init-defaults
  (add-to-list 'my-auto-save-exclude-major-mode-list 'message-mode))

(dolist (mode '(gnus-group-mode gnus-summary-mode gnus-article-mode))
  (add-to-list 'my-linum-inhibit-modes mode))

(with-eval-after-load 'ibuffer
  (when-let* ((groups (assoc "default" ibuffer-saved-filter-groups)))
    (setq ibuffer-saved-filter-groups (copy-tree ibuffer-saved-filter-groups))
    (setf (alist-get "default" ibuffer-saved-filter-groups nil nil #'equal)
          (append (cdr groups)
                  '(("gnus" (or (mode . message-mode)
                                (mode . mail-mode)
                                (mode . gnus-group-mode)
                                (mode . gnus-summary-mode)
                                (mode . gnus-article-mode)
                                (mode . bbdb-mode)
                                (name . "^\\.bbdb$")
                                (name . "^\\.newsrc-dribble"))))))))

;; Setup for `gnus-summary-mode'
(with-eval-after-load 'gnus-sum
  (defhydra my-hydra-gnus-summary (:color blue)
    "
[_F_] Forward (C-c C-f)             [_s_] Show thread
[_e_] Resend (S D e)                [_h_] Hide thread
[_r_] Reply                         [_n_] Refresh (/ N)
[_R_] Reply with original           [_!_] Mail -> disk
[_w_] Reply all (S w)               [_d_] Disk -> mail
[_W_] Reply all with original (S W) [_c_] Read all
[_G_] Search current folder         [_#_] Mark
[_b_] Switch Gnus buffer            [_A_] Show Raw article
"
    ("s" gnus-summary-show-thread)
    ("h" gnus-summary-hide-thread)
    ("n" gnus-summary-insert-new-articles)
    ("F" gnus-summary-mail-forward)
    ("!" gnus-summary-tick-article-forward)
    ("b" dianyou-switch-gnus-buffer)
    ("d" gnus-summary-put-mark-as-read-next)
    ("c" gnus-summary-catchup-and-exit)
    ("e" gnus-summary-resend-message-edit)
    ("R" gnus-summary-reply-with-original)
    ("r" gnus-summary-reply)
    ("W" gnus-summary-wide-reply-with-original)
    ("w" gnus-summary-wide-reply)
    ("#" gnus-topic-mark-topic)
    ("A" gnus-summary-show-raw-article)
    ("G" dianyou-group-make-nnir-group)
    ("q" nil))
  ;; y is not used by default
  (define-key gnus-summary-mode-map "y" 'my-hydra-gnus-summary/body))

;; The launcher loads after the optional browser and RSS integrations.
(with-eval-after-load 'init-hydra
  (with-eval-after-load 'gnus-art
    (eval
     `(defhydra my-hydra-gnus-article (:color blue :columns 2)
        ("F" gnus-summary-mail-forward "Forward")
        ("r" gnus-summary-reply "Reply")
        ("R" gnus-article-reply-with-original "Reply with original")
        ("w" gnus-summary-wide-reply "Reply all")
        ("W" gnus-article-wide-reply-with-original "Reply all with original")
        ("o" (let ((file (gnus-mime-save-part))) (when file (my-copy-yank-str file))) "Save attachment")
        ,@(when (featurep 'init-browser)
            '(("v" my-browser-open-with-media-player "Play video/audio")
              ("B" my-browser-open-link-or-image-or-url "Open external browser")
              (";" eww-lnum-follow "Follow link")))
        ,@(when (featurep 'init-rss) '(("d" my-browser-download-rss-stream "Download stream")))
        ("b" dianyou-switch-gnus-buffer "Switch Gnus buffer")
        ("q" nil "Quit"))
     t)
    (define-key gnus-article-mode-map "y" 'my-hydra-gnus-article/body)))

(with-eval-after-load 'message
  (eval
   `(defhydra my-hydra-message (:color blue :columns 2)
      ,@(when (featurep 'init-contacts) '(("c" bbdb-complete-mail "Complete mail address")))
      ("a" mml-attach-file "Attach file")
      ("s" message-send-and-exit "Send mail")
      ("b" dianyou-switch-gnus-buffer "Switch Gnus buffer")
      ("i" dianyou-insert-email-address-from-received-mails "Insert email address")
      ,@(when (featurep 'init-org) '(("H" org-mime-htmlize "Convert to HTML mail")))
      ("p" dianyou-paste-image-from-clipboard "Paste image from clipboard")
      ("q" nil "Quit"))
   t))

(defun message-mode-hook-hydra-setup ()
  "Set up hydra for `message-mode'."
  (local-set-key (kbd "C-c C-y") 'my-hydra-message/body))
(add-hook 'message-mode-hook 'message-mode-hook-hydra-setup)

(provide 'init-gnus)
;;; init-gnus.el ends here
