;;; init-search.el --- Search configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'wgrep)
(require-package 'regex-tool)
(require-package 'pinyinlib)

(autoload 'diff-lisp-mark-selected-text-as-a "diff-lisp" "" t)
(autoload 'diff-lisp-compare-with-b "diff-lisp" "" t)

(defun my-grep-pinyin-in-current-directory ()
  "Grep pinyin (no english) in current directory."
  (interactive)
  ;; grep Chinese using pinyinlib.
  (my-ensure 'fastctags)
  (let* ((fastctags-convert-grep-keyword
          (lambda (keyword)
            (cond
             ((> (length keyword) 0)
              (my-ensure 'pinyinlib)
              ;; only grep simplified Chinese
              (pinyinlib-build-regexp-string keyword t nil t))
             (t
              keyword)))))
    (fastctags-grep-current-directory)))

(defun my-grep-pinyin-in-project ()
  "Grep pinyin (no english) in project."
  (interactive)
  ;; grep Chinese using pinyinlib.
  (my-ensure 'fastctags)
  (let* ((fastctags-convert-grep-keyword
          (lambda (keyword)
            (cond
             ((> (length keyword) 0)
              (my-ensure 'pinyinlib)
              ;; only grep simplified Chinese
              (pinyinlib-build-regexp-string keyword t nil t))
             (t
              keyword)))))
    (fastctags-grep)))

(defvar my-search-text-history nil "Recent search strings, newest first.")

(defun my-select-from-search-text-history ()
  "Copy a previous search string to the clipboard and kill ring."
  (interactive)
  (let ((selected (completing-read "Search text history:" my-search-text-history)))
    (when selected
      (my-copy-yank-str selected)
      (message "%s => clipboard & yank ring" selected))))

(defun my-cc-isearch-string (&rest args)
  "Record `isearch-string' after a search, ignoring its ARGS."
  (ignore args)
  (when (and isearch-string
             (>= (length isearch-string) 3))
    (setq my-search-text-history
          (cons isearch-string
                (delete isearch-string my-search-text-history)))
    (when (> (length my-search-text-history) 100)
      (setcdr (nthcdr 99 my-search-text-history) nil))))

;; {{ isearch
;; Use regex to search by default
(global-set-key (kbd "C-M-s") 'isearch-forward-regexp)
(global-set-key (kbd "C-M-r") 'isearch-backward-regexp)
(define-key isearch-mode-map (kbd "C-o") 'isearch-occur)
;; }}

;;; {{ display long lines in truncated style (end line with $)
(defun my-long-lines-setup ()
  "Set up long lines."
  (setq-local truncate-lines t)
  (setq-local truncate-partial-width-windows t)
  (setq-local long-line-threshold 200)
  (setq-local large-hscroll-threshold 300))
(add-hook 'grep-mode-hook 'my-long-lines-setup)
;; }}

;; {{ regular expression tools
(defun my-create-regex-from-kill-ring (&optional n)
  "Create extended regex from first N items of `kill-ring'."
  (interactive "p")
  (when (and kill-ring (> (length kill-ring) 0))
    (if (> n (length kill-ring))
        (setq n (length kill-ring)))
    (let* ((rlt (mapconcat 'identity (cl-subseq kill-ring 0 n) "|")))
      (setq rlt (replace-regexp-in-string "(" "\\\\(" rlt))
      (my-copy-yank-str rlt)
      (message (format "%s => kill-ring&clipboard" rlt)))))
;; }}

(with-eval-after-load 'grep
  ;; eacl and other general grep (rgrep, grep ...) setup
  (dolist (v '("auto"
               "target"
               "node_modules"
               "bower_components"
               "*dist"
               ".sass_cache"
               ".cache"
               ".npm"
               "elpa"))
    (add-to-list 'grep-find-ignored-directories v))
  (dolist (v '("*.min.js"
               "*.map"
               "*.bundle.js"
               "*.min.css"
               "tags"
               "TAGS"
               "GTAGS"
               "GRTAGS"
               "GPATH"
               "cscope.files"
               "*.json"
               "*.log"))
    (add-to-list 'grep-find-ignored-files v))

  ;; wgrep and rgrep, inspired by http://oremacs.com/2015/01/27/my-refactoring-workflow/
  (define-key grep-mode-map
              (kbd "C-x C-q") 'wgrep-change-to-wgrep-mode))

(defun my-wgrep-mark-deletion-hack (&optional arg)
  "After mark a line for deletion, move to next line.
ARG is ignored."
  (ignore arg)
  (forward-line))
(advice-add 'wgrep-mark-deletion :after #'my-wgrep-mark-deletion-hack)

;; wgrep and rgrep, inspired by http://oremacs.com/2015/01/27/my-refactoring-workflow/
(with-eval-after-load 'wgrep
  (define-key grep-mode-map (kbd "C-c C-c") #'wgrep-finish-edit))

;; {{ wgrep setup
(with-eval-after-load 'wgrep
  ;; save the change after wgrep finishes the job
  (setq wgrep-auto-save-buffer t)
  (setq wgrep-too-many-file-length 2024))
;; }}

;; {{ search by pinyin initials
(defun my-pinyin-initials-regexp (s)
  "Match string S as pinyin initials."
  (my-ensure 'pinyinlib)
  (when (and (stringp s)
             (string-match-p "^[a-zA-Z ]+$" s))
    (replace-regexp-in-string " " ".*" (pinyinlib-build-regexp-string (downcase s) t))))

;;; Uncomment below code if you need search by pinyin initials
;; (unless (memq #'my-pinyin-initials-regexp orderless-matching-styles)
;;   (push #'my-pinyin-initials-regexp orderless-matching-styles))

;; }}

(my-comma-leader-def
  "sh" 'my-select-from-search-text-history
  "dc" 'my-grep-pinyin-in-current-directory
  "dg" 'my-grep-pinyin-in-project)

;; {{ remember what we searched
;; http://emacs.stackexchange.com/questions/24099/how-to-yank-text-to-search-command-after-in-evil-mode/
(advice-add 'evil-search-incrementally :after #'my-cc-isearch-string)
(advice-add 'evil-search-word :after #'my-cc-isearch-string)
(advice-add 'evil-visualstar/begin-search :after #'my-cc-isearch-string)
;; }}

(provide 'init-search)
;;; init-search.el ends here
