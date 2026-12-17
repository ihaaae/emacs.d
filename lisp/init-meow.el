;;; init-meow.el --- Selection-first editing  -*- lexical-binding: t -*-

;;; Code:

(require 'meow)
(require 'hippie-exp)
(declare-function markdown-cycle "markdown-mode")
(require-init 'init-meow-objects)
(require-init 'init-meow-pinyin)

;; The comment SDK optionally requires Evil even when only its native commands
;; are wanted.  Keep the rollback installation out of that one lookup.
(let ((load-path (seq-remove (lambda (dir)
                               (and dir (string-match-p "/evil-[0-9][^/]*/*\\'" dir)))
                             load-path)))
  (require 'evil-nerd-commenter))
(evilnc-default-hotkeys t)
(require 'evil-matchit)

(defun my-meow-complete-line (arg)
  "Complete the line using the current buffer and then other buffers with ARG."
  (interactive "P")
  (let ((hippie-expand-try-functions-list '(try-expand-line try-expand-line-all-buffers)))
    (hippie-expand arg)))

(defun my-meow-replace-in-buffer ()
  "Query-replace the selected text or symbol throughout the accessible buffer."
  (interactive)
  (let* ((from (or (and (use-region-p)
                        (buffer-substring-no-properties (region-beginning) (region-end)))
                   (thing-at-point 'symbol t) (read-string "Replace: ")))
         (to (read-string (format "Replace %s with: " from))))
    (when (string-empty-p from) (user-error "Empty search string"))
    (deactivate-mark)
    (save-excursion
      (goto-char (point-min))
      (query-replace from to))))

(defun my-meow-yank-comment ()
  "Save the selection or current line before commenting it."
  (interactive)
  (let ((beg (if (use-region-p) (region-beginning) (line-beginning-position)))
        (end (if (use-region-p) (region-end) (line-end-position))))
    (kill-new (buffer-substring-no-properties beg end))
    (comment-region beg end)))

(defun my-meow-record-search (search)
  "Share Meow SEARCH with the search history menu."
  (let ((isearch-string search)) (my-cc-isearch-string)))
(advice-add 'meow--push-search :after #'my-meow-record-search)
(add-hook 'isearch-mode-end-hook #'my-cc-isearch-string)

(setq meow-cheatsheet-layout meow-cheatsheet-layout-qwerty
      meow-keypad-leader-dispatch (make-sparse-keymap))
(dotimes (i 10)
  (define-key meow-keypad-leader-dispatch (number-to-string i) #'meow-digit-argument)
  (define-key meow-normal-state-keymap (number-to-string i)
              (intern (format "meow-expand-%d" i))))
(define-key meow-keypad-leader-dispatch "/" #'meow-keypad-describe-key)
(define-key meow-keypad-leader-dispatch "?" #'meow-cheatsheet)

;; QWERTY, with the three upstream prefixes reserved for General.
(define-key meow-normal-state-keymap " " nil)
(general-define-key :keymaps 'meow-normal-state-keymap
  "-" 'negative-argument ":" 'meow-reverse "\\" 'meow-keypad
  "/" 'meow-inner-of-thing "." 'meow-bounds-of-thing
  "[" 'meow-beginning-of-thing "]" 'meow-end-of-thing
  "a" 'meow-append "A" 'meow-open-below
  "b" 'meow-back-word "B" 'meow-back-symbol
  "c" 'meow-change "d" 'meow-delete "D" 'meow-backward-delete
  "e" 'meow-next-word "E" 'meow-next-symbol
  "f" 'meow-find "g" 'meow-cancel-selection "G" 'meow-grab
  "h" 'meow-left "H" 'meow-left-expand
  "i" 'meow-insert "I" 'meow-open-above
  "j" 'meow-next "J" 'meow-next-expand
  "k" 'meow-prev "K" 'meow-prev-expand
  "l" 'meow-right "L" 'meow-right-expand
  "m" 'meow-join "n" 'meow-search "o" 'meow-block "O" 'meow-to-block
  "p" 'meow-yank "q" 'meow-quit "Q" 'meow-goto-line
  "r" 'meow-replace "R" 'meow-swap-grab "s" 'meow-kill "t" 'meow-till
  "u" 'meow-undo "U" 'meow-undo-in-selection "v" 'meow-visit
  "w" 'meow-mark-word "W" 'meow-mark-symbol
  "x" 'meow-line "X" 'meow-goto-line
  "y" 'meow-save "Y" 'meow-sync-grab "z" 'meow-pop-selection
  "'" 'repeat "<escape>" 'ignore "%" 'evilmi-jump-items-native
  "C-]" 'fastctags-nav-find-tag-at-point "M-." 'xref-find-definitions)

(defun my-meow-insert-pair ()
  "Handle kj and ,/ in Insert, replaying any unrelated event unchanged."
  (interactive)
  (let* ((comma (eq last-command-event ?,))
         (next (let ((inhibit-quit t)) (read-event nil nil (if comma 0.5 0.3)))))
    (cond
     ((and comma (eq next ?/)) (my-toggle-input-method))
     ((and (not comma) (eq next ?j)) (meow-insert-exit))
     (t
      (when next (push (cons t next) unread-command-events))
      (call-interactively #'self-insert-command)))))

(define-key meow-insert-state-keymap "k"
            '(menu-item "" my-meow-insert-pair
                        :filter (lambda (cmd) (unless current-input-method cmd))))
(general-define-key :keymaps 'meow-insert-state-keymap
  "C-x C-n" 'my-meow-complete-line "C-x C-p" 'my-meow-complete-line
  "C-]" 'aya-expand "M-j" 'yas-expand)

(general-create-definer my-comma-leader-def :prefix "," :keymaps 'meow-normal-state-keymap)
(general-create-definer my-space-leader-def :prefix "SPC" :keymaps 'meow-normal-state-keymap)
(general-create-definer my-semicolon-leader-def :prefix ";" :keymaps 'meow-normal-state-keymap)
(require-init 'init-leader)

(my-comma-leader-def
  "," 'evilnc-comment-or-uncomment-lines "." 'evilnc-copy-and-comment-lines
  "cy" 'my-meow-yank-comment "ll" 'evilnc-quick-comment-or-uncomment-to-the-line
  "cs" 'evilnc-comment-box "cv" 'evilnc-toggle-invert-comment-line-by-line
  "cR" 'comment-or-uncomment-region
  "m" 'point-to-register "'" 'jump-to-register
  "wh" 'windmove-left "wj" 'windmove-down "wk" 'windmove-up "wl" 'windmove-right
  "wH" 'combobulate-navigate-previous "wL" 'combobulate-navigate-next
  "wM" 'combobulate-navigate-up "gh" 'beginning-of-defun "go" 'goto-char
  "vv" 'xref-find-definitions "rb" 'my-meow-replace-in-buffer
  "sa" 'my-meow-surround-add "sr" 'my-meow-surround-replace "sd" 'my-meow-surround-delete
  "ur" 'undo-fu-only-redo
  "Y" (lambda () (interactive) (kill-ring-save (point) (line-end-position))))

;; Keep native keys in special buffers, including SPC and Escape.
(define-key meow-motion-state-keymap " " nil)
(define-key meow-motion-state-keymap [escape] nil)
(dolist (rule my-initial-evil-state-per-major-mode)
  (setf (alist-get (car rule) meow-mode-state-list)
        (if (eq (cdr rule) 'normal) 'normal 'motion)))

(defun my-meow-buffer-state (original &optional mode)
  "Apply buffer-name exceptions before ORIGINAL resolves MODE."
  (if (and (not mode) (assoc-default (buffer-name) my-initial-evil-state-per-buffer-name
                                     #'string-match-p))
      'motion
    (funcall original mode)))
(advice-add 'meow--mode-get-state :around #'my-meow-buffer-state)

(defvar-local my-meow-local-maps nil)
(defun my-meow-local-keys ()
  "Override only the affected state in buffers with mode-specific commands."
  (let ((normal (make-sparse-keymap)) (insert (make-sparse-keymap)))
    (setq-local my-meow-local-maps `((meow-normal-mode . ,normal)
                                     (meow-insert-mode . ,insert)))
    (cond
     ((derived-mode-p 'org-mode)
      (define-key normal (kbd "TAB") #'org-cycle)
      (define-key normal "^" #'org-beginning-of-line)
      (define-key normal "$" #'org-end-of-line)
      (define-key normal "<" #'org-do-promote)
      (define-key normal ">" #'org-do-demote)
      (define-key normal ",gh" #'outline-up-heading)
      (define-key normal ",gL" #'org-latex-preview)
      (define-key normal ";f" #'my-navigate-in-pdf)
      (define-key normal ";g" #'my-open-pdf-goto-page)
      (define-key normal ";Gh" #'my-browser-hacker-search))
     ((derived-mode-p 'markdown-mode)
      (define-key normal (kbd "TAB") #'markdown-cycle)
      (define-key normal ",gh" #'outline-up-heading))
     ((derived-mode-p 'js2-mode)
      (dolist (binding '(("de" . js2-display-error-list) ("nn" . js2-next-error)
                         ("te" . js2-mode-toggle-element) ("tf" . js2-mode-toggle-hide-functions)))
        (define-key insert (vconcat (kbd "M-SPC") (car binding)) (cdr binding))
        (unless my-lightweight-mode-p
          (define-key normal (concat " " (car binding)) (cdr binding))))
      (define-key normal " N" (lookup-key meow-normal-state-keymap " n")))
     ((derived-mode-p 'ffip-diff-mode)
      (define-key normal "q" (lambda () (interactive) (quit-window t)))
      (define-key normal (kbd "RET") #'ffip-diff-find-file)
      (define-key normal "o" #'ffip-diff-find-file)
      (define-key normal "a" #'ffip-diff-apply-hunk)
      (define-key normal "u" (if (fboundp 'undo-ignore-read-only)
                                 #'undo-ignore-read-only 'diff-undo))))))

(dolist (hook '(org-mode-hook markdown-mode-hook js2-mode-hook ffip-diff-mode-hook))
  (add-hook hook #'my-meow-local-keys))

(defvar-local my-meow-native-editing nil)
(defun my-meow-toggle-native ()
  "Toggle native editing in this buffer."
  (interactive)
  (setq my-meow-native-editing (meow-normal-mode-p))
  (if my-meow-native-editing (meow-motion-mode 1) (meow-normal-mode 1)))
(define-key meow-normal-state-keymap (kbd "C-z") #'my-meow-toggle-native)
(define-key meow-motion-state-keymap (kbd "C-z")
            '(menu-item "" my-meow-toggle-native
                        :filter (lambda (cmd) (and my-meow-native-editing cmd))))

(defvar-local my-meow-before-timemachine nil)
(defun my-meow-timemachine-keys ()
  "Give Git Timemachine its own keys until it exits."
  (cond ((bound-and-true-p git-timemachine-mode)
         (setq my-meow-before-timemachine meow--current-state)
         (meow-motion-mode 1))
        (my-meow-before-timemachine
         (meow--switch-state my-meow-before-timemachine)
         (setq my-meow-before-timemachine nil))))
(add-hook 'git-timemachine-mode-hook #'my-meow-timemachine-keys)

(meow-global-mode 1)
(add-to-list 'emulation-mode-map-alists 'my-meow-local-maps)

(provide 'init-meow)
;;; init-meow.el ends here
