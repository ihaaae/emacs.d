;;; init-org.el --- org file management  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'toc-org)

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

  (my-ensure 'org-clock)

  (defun my-org-refile-hack (orig-func &rest args)
    "When `org-refile' scans org files, skip user's own code in `org-mode-hook'."
    (let* ((my-force-buffer-file-temp-p t))
      (apply orig-func args)))
  (advice-add 'org-refile :around #'my-org-refile-hack)

  ;; misc
  (setq org-log-done 'time
        org-edit-src-content-indentation 0
        org-edit-timestamp-down-means-later t
        org-agenda-start-on-weekday nil ; start on the current day
        org-agenda-include-diary t
        org-agenda-window-setup 'current-window
        org-fast-tag-selection-single-key 'expert
        ;; org-startup-indented t
        ;; {{ org 8.2.6 has some performance issue. Here is the workaround.
        ;; @see http://punchagan.muse-amuse.in/posts/how-i-learnt-to-use-emacs-profiler.html
        org-agenda-inhibit-startup t ;; ~50x speedup
        org-agenda-use-tag-inheritance nil ;; 3-4x speedup
        ;; }}
        org-tags-column 80

        ;; Refile targets include this file and any file contributing to the agenda - up to 5 levels deep
        org-refile-targets '((nil :maxlevel . 5) (org-agenda-files :maxlevel . 5))
        org-refile-use-outline-path 'file
        org-outline-path-complete-in-steps nil
        org-todo-keywords (quote ((sequence "TODO(t)" "STARTED(s)" "|" "DONE(d!/!)")
                                  (sequence "WAITING(w@/!)" "SOMEDAY(S)" "PROJECT(P@)" "|" "CANCELLED(c@/!)")))
        org-imenu-depth 5))

(defun my-insert-file-link-from-clipboard ()
  "Make sure the full path of file exist in clipboard.
This command will convert full path into relative path.
Then insert it as a local file link in `org-mode'."
  (interactive)
  (insert (format "[[file:%s]]" (file-relative-name (my-gclip)))))

(defun org-mode-hook-hydra-setup ()
  "Set up hydra for org file."
  (local-set-key (kbd "C-c C-y") 'my-hydra-launcher/body))
(add-hook 'org-mode-hook 'org-mode-hook-hydra-setup)

(evil-declare-key 'normal org-mode-map
  "gh" 'outline-up-heading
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
