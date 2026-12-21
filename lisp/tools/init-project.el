;;; init-project.el --- Project configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'find-file-in-project)
(require-package 'findr)
(require-package 'jump)

(autoload 'ffip-diff-mode "find-file-in-project" nil t)
(autoload 'fastctags-nav-find-tag-at-point "fastctags" "" t)
(autoload 'fastctags-nav-goto-definition-xref "fastctags")
(autoload 'fastctags-push-marker-stack "fastctags")
(autoload 'fastctags-scan-code "fastctags" "" t)
(autoload 'fastctags-filename-p "fastctags")
(autoload 'fastctags-grep "fastctags" "" t)
(autoload 'fastctags-grep-current-directory "fastctags" "" t)
(autoload 'fastctags-nav-recent-tag "fastctags" "" t)
(autoload 'fastctags-auto-setup "fastctags")
(autoload 'imenu-extra-auto-setup "imenu-extra" "" t)

(with-eval-after-load 'find-file-in-project
  (defun my-search-git-reflog-code ()
    (let* ((default-directory (my-git-root-dir)))
      (shell-command-to-string (format "git --no-pager reflog --date=short -S\"%s\" -p"
                                       (read-string "Regex: ")))))
  (push 'my-search-git-reflog-code ffip-diff-backends)
  (setq ffip-match-path-instead-of-filename t))

;; complete&navigate code using fastctags
(my-run-with-idle-timer 1 #'fastctags-auto-setup)

;; {{ recentf-mode
(setq recentf-max-saved-items 2048
      recentf-exclude '("/tmp/"
                        ;; "/home/[a-z]\+/\\.[a-df-z]" ; configuration file should not be excluded
                        ;; "/ssh:"
                        "/sudo:"
                        "recentf$"
                        "company-statistics-cache\\.el$"
                        "/\\(TAGS\\|GTAGS\\|GRAGS\\|GPATH\\)$"
                        "\\.\\(mkv\\|mp[34]\\|avi\\|wav\\|docx?\\|xlsx?\\|sub\\|srt\\|ass\\)$"
                        "1080p\\|720p\\|480p"))
;; }}

;; {{ recent files
(defvar my-git-recent-files-extra-options ""
  "Extra options for git recent files.
For example, could be \"---author=MyName\"")

(defmacro my-git-extract-file (n items rlt)
  "Extract Nth item from ITEMS as a file candidate.
The candidate could be placed in RLT."
  `(let* ((file (string-trim (nth ,n ,items))))
     (when (file-exists-p file)
       (push (cons file (file-truename file)) ,rlt))))

(defun my-git-recent-files ()
  "Get files in my recent git commits."
  (let* ((default-directory (my-git-root-dir))
         ;; two weeks is a sprint, minus weekend and days for sprint review and test
         (cmd (format "git --no-pager log %s --name-status --since=\"10 days ago\" --pretty=format:"
                      my-git-recent-files-extra-options))
         (lines (my-lines-from-command-output cmd))
         items
         rlt)
    (when lines
      (dolist (l lines)
        (setq items (split-string l "[ \t]+" l))
        (cond
         ((= (length items) 2)
          (my-git-extract-file 1 items rlt))
         ((= (length items) 3)
          (my-git-extract-file 1 items rlt)
          (my-git-extract-file 2 items rlt)))))
    rlt))

(defun my-recentf (&optional n)
  "Find a file on `recentf-list'.
If N is 1, only list files in current project.
If N is 2, list files in my recent 20 commits."
  (interactive "P")
  (my-ensure 'recentf)
  (my-ensure 'project)
  (recentf-mode 1)
  (let* ((files recentf-list)
         hint)
    (cond
     ((eq n 1)
      (let* ((root (ffip-project-root))
             (root-dir (if root (file-truename root))))
        (setq hint (format "Recent files in %s: " root-dir))
        (setq files
              (delete-dups
               (cl-remove-if-not
                (lambda (f)
                  (file-in-directory-p f root-dir))
                files)))))
     ((eq n 2)
      (setq hint (format "Files in recent 10 days Git commits: "))
      (setq files (my-git-recent-files)))

     (t
      (setq hint "Recent files: ")))

    (let* ((completion-ignore-case t)
           (file (completing-read hint files nil t)))
      (unless (string-empty-p file)
        (find-file file)))))
;; }}

(with-eval-after-load 'find-file-in-project
  (defhydra my-hydra-diff (:color blue)
    "
[_k_] Previous hunk
[_j_] Next hunk
[_p_] Previous file
[_n_] Next file
"
    ("k" diff-hunk-prev)
    ("j" diff-hunk-next)
    ("p" diff-file-prev)
    ("n" diff-file-next)
    ("q" nil)))
(defun ffip-diff-mode-hook-hydra-setup ()
  "Set up hydra for `ffip-diff-mode'."
  (local-set-key (kbd "C-c C-y") 'my-hydra-diff/body))
(add-hook 'ffip-diff-mode-hook 'ffip-diff-mode-hook-hydra-setup)

;; ffip-diff-mode (read only) evil setup
(defun my-ffip-diff-mode-hook-setup ()
  "Set up key bindings in diff."
  (evil-local-set-key 'normal "q" (lambda () (interactive) (quit-window t)))
  (evil-local-set-key 'normal (kbd "RET") #'ffip-diff-find-file)
  ;; "C-c C-a" is binding to `diff-apply-hunk' in `diff-mode'
  (evil-local-set-key 'normal "u" #'diff-undo)
  (evil-local-set-key 'normal "a" #'ffip-diff-apply-hunk)
  (evil-local-set-key 'normal "o" #'ffip-diff-find-file))
(add-hook 'ffip-diff-mode-hook #'my-ffip-diff-mode-hook-setup)

(my-comma-leader-def
  "rr" 'my-recentf
  "tt" 'find-file-in-current-directory
  "jj" 'find-file-in-project-at-point
  "kk" 'find-file-in-project-by-selected
  "ip" 'find-file-in-project
  "kn" 'find-file-with-similar-name ; ffip v5.3.1
  "kd" 'find-directory-in-project-by-selected
  "ft" 'fastctags-nav-find-tag
  "rt" 'fastctags-nav-recent-tag)

(define-key evil-visual-state-map (kbd "C-]") #'fastctags-nav-find-tag-at-point)
(define-key evil-insert-state-map (kbd "C-x C-n") #'evil-complete-next-line)

(my-comma-leader-def
  "dd" 'fastctags-grep-current-directory
  "qq" 'fastctags-grep)

(provide 'init-project)
;;; init-project.el ends here
