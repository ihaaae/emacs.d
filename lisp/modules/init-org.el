;;; init-org.el --- org file management  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'toc-org)
(require-package 'htmlize) ; prefer stable version
(require-package 'org-re-reveal)

(autoload 'org2nikola-export-subtree "org2nikola" "" t)
(autoload 'org2nikola-rerender-published-posts "org2nikola" "" t)

;; some cool org tricks
;; @see http://emacs.stackexchange.com/questions/13820/inline-verbatim-and-code-with-quotes-in-org-mode

(with-eval-after-load 'org-clock
  ;; Change task state to STARTED when clocking in
  (setq org-clock-in-switch-to-state "STARTED")
  ;; Save clock data and notes in the LOGBOOK drawer
  (setq org-clock-into-drawer t)
  ;; Removes clocked tasks with 0:00 duration
  (setq org-clock-out-remove-zero-time-clocks t)

  ;; Show the clocked-in task - if any - in the header line
  (defun my-show-org-clock-in-header-line ()
    (setq header-line-format '((" " org-mode-line-string " "))))

  (defun my-hide-org-clock-from-header-line ()
    (setq header-line-format nil))

  (add-hook 'org-clock-in-hook 'my-show-org-clock-in-header-line)
  (add-hook 'org-clock-out-hook 'my-hide-org-clock-from-header-line)
  (add-hook 'org-clock-cancel-hook 'my-hide-org-clock-from-header-line)

  (define-key org-clock-mode-line-map [header-line mouse-2] 'org-clock-goto)
  (define-key org-clock-mode-line-map [header-line mouse-1] 'org-clock-menu))

;; {{ org2nikola set up
(setq org2nikola-output-root-directory "~/.config/nikola")
;; }}

(defun org-mode-hook-setup ()
  "Set up `org-mode'."
  (unless (my-buffer-file-temp-p)
    (setq-local evil-auto-indent nil)

    ;; don't spell check double words
    (setq-local wucuo-flyspell-check-doublon nil)

    ;; create updated table of contents of org file
    ;; @see https://github.com/snosov1/toc-org
    (toc-org-enable)

    ;; default `org-indent-line' inserts extra spaces at the beginning of lines
    (setq-local indent-line-function 'indent-relative)

    ;; display wrapped lines instead of truncated lines
    (setq-local truncate-lines nil)
    (setq-local word-wrap t)))
(add-hook 'org-mode-hook 'org-mode-hook-setup)

(with-eval-after-load 'org
  (my-ensure 'imenu) ; set up org imenu function
  ;; {{
  (defvar my-org-src--saved-temp-window-config nil
    "Window layout before edit special element.")
  (defun my-org-edit-special (&optional arg)
    "Save current window layout before `org-edit' buffer is open.
ARG is ignored."
    (ignore arg)
    (unless my-org-src--saved-temp-window-config
      (setq my-org-src--saved-temp-window-config
            (current-window-configuration))))

  (defun my-org-edit-src-exit ()
    "Restore the window layout that was saved before `org-edit-special' is called."
    (when my-org-src--saved-temp-window-config
      (set-window-configuration my-org-src--saved-temp-window-config)
      (setq my-org-src--saved-temp-window-config nil)))


  ;; org 9.3 do not restore windows layout when editing special element
  (advice-add 'org-edit-special :before 'my-org-edit-special)
  (advice-add 'org-edit-src-exit :after 'my-org-edit-src-exit)
  ;; }}

  ;; for `org-latex-preview', cli tool dvisvgm is required.
  (setq org-preview-latex-default-process 'dvisvgm) ; dvi => svg
  ;; (setq org-latex-preview-auto-mode t) ; may hang GUI emacs
  (plist-put org-format-latex-options :scale 2.0) ; adjust svg image in `org-latex-preview'

  (my-ensure 'org-clock)

  ;; org-re-reveal requires org 8.3
  (my-ensure 'org-re-reveal)

  ;; odt export
  (push 'odt org-export-backends)

  ;; markdown export
  (my-ensure 'ox-md)
  (add-to-list 'org-export-backends 'md)

  (defun my-org-publish-hack (orig-func &rest args)
    "Stop running `major-mode' hook when `org-publish'."
    (let* ((my-load-user-customized-major-mode-hook nil))
      (apply orig-func args)))
  (advice-add 'org-publish :around #'my-org-publish-hack)

  ;; {{ convert from odt to other format (doc, pdf, ...)
  (defun my-setup-odt-org-convert-process ()
    (interactive)
    (let* ((cmd "/Applications/LibreOffice.app/Contents/MacOS/soffice"))
      (when (and my-macos-p (file-exists-p cmd))
        ;; org v8
        (setq org-odt-convert-processes
              '(("LibreOffice" "/Applications/LibreOffice.app/Contents/MacOS/soffice --headless --convert-to %f%x --outdir %d %i"))))))
  (my-setup-odt-org-convert-process)
  ;; }}

  (defun my-org-refile-hack (orig-func &rest args)
    "When `org-refile' scans org files, skip user's own code in `org-mode-hook'."
    (let* ((my-force-buffer-file-temp-p t))
      (apply orig-func args)))
  (advice-add 'org-refile :around #'my-org-refile-hack)

  ;; {{ export org-mode in Chinese into PDF
  ;; @see http://freizl.github.io/posts/tech/2012-04-06-export-orgmode-file-in-Chinese.html
  ;; and you need install texlive-xetex on different platforms
  ;; To install texlive-xetex:
  ;;    `sudo USE="cjk" emerge texlive-xetex` on Gentoo Linux
  (setq org-latex-pdf-process
        '("xelatex -interaction nonstopmode -output-directory %o %f"
          "xelatex -interaction nonstopmode -output-directory %o %f"
          "xelatex -interaction nonstopmode -output-directory %o %f")) ;; org v8
  ;; }}

  ;; {{ org-babel
  (org-babel-do-load-languages
   'org-babel-load-languages
   `((emacs-lisp . t)
     (julia . t)
     (python . t)
     (C . t)
     (lisp . t)
     (latex . t)
     (shell . t)
     (lua . t)
     (js . t)
     ,@(when (and (featurep 'init-science) (or my-linux-p my-wsl-p)
                  (executable-find "jupyter"))
         '((jupyter . t)))))

  ;; disable prompt when executing code block in org mode
  (setq org-confirm-babel-evaluate nil)
  ;; }}

  ;; misc
  (setq org-log-done 'time
        org-edit-src-content-indentation 0
        org-edit-timestamp-down-means-later t
        org-agenda-start-on-weekday nil ; start on the current day
        org-agenda-include-diary t
        org-agenda-window-setup 'current-window
        org-fast-tag-selection-single-key 'expert
        org-export-kill-product-buffer-when-displayed t
        ;; org-startup-indented t
        ;; {{ org 8.2.6 has some performance issue. Here is the workaround.
        ;; @see http://punchagan.muse-amuse.in/posts/how-i-learnt-to-use-emacs-profiler.html
        org-agenda-inhibit-startup t ;; ~50x speedup
        org-agenda-use-tag-inheritance nil ;; 3-4x speedup
        ;; }}
        ;; org v8
        org-odt-preferred-output-format "doc"
        org-tags-column 80

        ;; Refile targets include this file and any file contributing to the agenda - up to 5 levels deep
        org-refile-targets '((nil :maxlevel . 5) (org-agenda-files :maxlevel . 5))
        org-refile-use-outline-path 'file
        org-outline-path-complete-in-steps nil
        org-todo-keywords (quote ((sequence "TODO(t)" "STARTED(s)" "|" "DONE(d!/!)")
                                  (sequence "WAITING(w@/!)" "SOMEDAY(S)" "PROJECT(P@)" "|" "CANCELLED(c@/!)")))
        org-imenu-depth 5))

;; {{ support MY packages which are not included in melpa
(setq org2nikola-use-verbose-metadata t) ; for nikola 7.7+
;; }}

(defun my-insert-file-link-from-clipboard ()
  "Make sure the full path of file exist in clipboard.
This command will convert full path into relative path.
Then insert it as a local file link in `org-mode'."
  (interactive)
  (insert (format "[[file:%s]]" (file-relative-name (my-gclip)))))

(defvar org-agenda-files)
(defvar org-tags-match-list-sublevels)
(defvar my-org-agenda-files '("~/blog/")
  "My org agenda files.")
(defun my-org-tags-view (&optional match)
  "Show all headlines for org files matching a TAGS criterion.
MATCH is optional tag match."
  (interactive)
  (let* ((org-agenda-files my-org-agenda-files)
         (org-tags-match-list-sublevels nil))
    (org-tags-view nil match)))

(defun my-org-tags-view-food ()
  "Show all headlines for org files matching a TAGS criterion."
  (interactive)
  (my-org-tags-view "food"))

(defun org-mode-hook-hydra-setup ()
  "Set up hydra for org file."
  (local-set-key (kbd "C-c C-y") 'my-hydra-launcher/body))
(add-hook 'org-mode-hook 'org-mode-hook-hydra-setup)

(evil-declare-key 'normal org-mode-map
  "gh" 'outline-up-heading
  "gl" 'org-latex-preview
  "$" 'org-end-of-line ; smarter behavior on headlines etc.
  "^" 'org-beginning-of-line ; ditto
  "<" 'org-do-promote
  ">" 'org-do-demote
  (kbd "TAB") #'org-cycle)

(my-comma-leader-def
  ;; Org's C-c sequences.  The angle brackets also work on a region.
  "c$" 'org-archive-subtree
  "c<" 'org-do-promote
  "c>" 'org-do-demote
  "cxi" 'org-clock-in
  "cxo" 'org-clock-out
  "cxr" 'org-clock-report ; r for report, unlike current Org's C-c C-x C-r

  ;; Org commands outside the C-c family.
  "og" 'org-agenda
  "otl" 'org-toggle-link-display)

(provide 'init-org)
;;; init-org.el ends here
