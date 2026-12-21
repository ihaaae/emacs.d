;;; init-editing.el --- Editing configuration  -*- lexical-binding: t -*-

;;; Code:

;; {{ narrow region
(defun narrow-to-region-indirect-buffer-maybe (start end use-indirect-buffer)
  "Indirect buffer could multiple widen on same file.
Text from START to END is narrowed with USE-INDIRECT-BUFFER flag."
  (if (region-active-p) (deactivate-mark))
  (if use-indirect-buffer
      (with-current-buffer (clone-indirect-buffer
                            (generate-new-buffer-name
                             (format "%s-indirect-:%s-:%s"
                                     (buffer-name)
                                     (line-number-at-pos start)
                                     (line-number-at-pos end)))
                            'display)
        (narrow-to-region start end)
        (goto-char (point-min)))
    (narrow-to-region start end)))

;; {{ electric pair
(defun my-normal-word-before-point-p (position n fn)
  "A normal word exists before POSITION.
N characters before current point is checked.
FN checks these characters belong to normal word characters."
  (save-excursion
    (goto-char position)
    ;; sample N characters before POSITION
    (let* ((rlt t)
           (i 0))
      (while (and (< i n) rlt)
        (let* ((c (char-before (- (point) i))))
          (when (not (and c (funcall fn c)))
            (setq rlt nil)))
        (setq i (1+ i)))
      rlt)))

(defun my-electric-pair-inhibit (char)
  "Customize electric pair when input CHAR."
  (let* (rlt
         (quote-chars '(34 39))
         (word-fn (lambda (c)
                    (or (and (<= ?a c) (<= c ?z))
                        (and (<= ?A c) (<= c ?Z))
                        (and (<= ?0 c) (<= c ?9))))))
    (cond
     ((and (memq major-mode '(minibuffer-inactive-mode))
           (not (string-match "^Eval:" (buffer-string))))
      (setq rlt t))

     ;; Don't insert extra single/double quotes at the end of word
     ;; Also @see https://github.com/redguardtoo/emacs.d/issues/892#issuecomment-740259242
     ((and (memq (char-before (point)) quote-chars)
           (my-normal-word-before-point-p (1- (point)) 4 word-fn))
      (setq rlt t))

     (t
      (setq rlt (electric-pair-default-inhibit char))))

    rlt))

(with-eval-after-load 'elec-pair
  (setq electric-pair-inhibit-predicate #'my-electric-pair-inhibit))
;; }}

(defun my-toggle-indentation ()
  "Toggle indentation."
  (interactive)
  (setq indent-tabs-mode (not indent-tabs-mode))
  (message "indent-tabs-mode=%s" indent-tabs-mode))

(defun my-insert-date ()
  "Insert current date."
  (interactive)
  (insert (format-time-string "%Y-%m-%d")))

;; compute the length of the marked region
(defun my-region-length ()
  "Length of a selected region."
  (interactive)
  (message (format "%d" (- (region-end) (region-beginning)))))

;; {{ unique lines
;; https://gist.github.com/ramn/796527
;; uniq-lines
(defun my-uniq-lines (start end)
  "Unique line of select region from START to END."
  (interactive "*r")
  (delete-duplicate-lines start end))
;; }}

;; Don't disable narrowing commands
(put 'narrow-to-region 'disabled nil)
(put 'narrow-to-page 'disabled nil)
(put 'narrow-to-defun 'disabled nil)

;; Ctrl-X, u/l  to upper/lowercase regions without confirm
(put 'downcase-region 'disabled nil)
(put 'upcase-region 'disabled nil)

(defun my-cleanup-buffer-safe ()
  "Perform a bunch of safe operations on the whitespace content of a buffer.
Does not indent buffer, because it is used for a `before-save-hook', and that
might be bad."
  (interactive)
  (untabify (point-min) (point-max))
  (delete-trailing-whitespace))

(defun my-count-items ()
  "Count items separated by SEPARATORS.  White spaces are ignored."
  (interactive)
  (let* ((separators (read-string "Separators (default is \",\"): "))
         (str (string-trim (cond
                            ((region-active-p)
                             (buffer-substring (region-beginning) (region-end)))
                            (t
                             (buffer-string))))))
    (when (equal separators "")
      (setq separators ","))
    (setq str (string-trim str separators separators))
    (message "%s has %d words separated by \"%s\"."
             (if (region-active-p) "Region" "Buffer")
             (length (split-string str separators))
             separators)))

(electric-pair-mode 1)

;; {{ Smart capitalization, case conversion, and punctuation correction.
(defun my-convert-punctuation (rg rp)
  "Look for regexp RG around point, and replace with RP.
Only applies to `text-mode'."
  (let ((f "\\(%s\\)\\(%s\\)")
        (space "[[:blank:]\n\r]*"))
    (when (and (derived-mode-p 'text-mode)
               (or (looking-at (format f space rg))
                   (looking-back (format f rg space)
                                 (max (point-min) (- (point) 100)))))
      (replace-match rp nil nil nil 1))))

(defun my-call-subword-cmd (fn)
  "Run function FN."
  (my-ensure 'subword)
  (call-interactively fn))

(defun my-capitalize ()
  "Capitalize region or word.
Also converts commas to full stops, and removes
an extra space at beginning of line."
  (interactive)
  (my-convert-punctuation "," ".")
  (if (use-region-p)
      (call-interactively #'capitalize-region)
    (when (looking-at "^ ")
      (delete-char 1))
    (my-call-subword-cmd #'subword-capitalize)))

(defun my-downcase ()
  "Downcase region or word.
Also converts full stops to commas."
  (interactive)
  (my-convert-punctuation "\\." ",")
  (if (use-region-p)
      (call-interactively #'downcase-region)
    (my-call-subword-cmd #'subword-downcase)))

(defun my-upcase ()
  "Upcase region or word."
  (interactive)
  (if (use-region-p)
      (call-interactively #'upcase-region)
    (my-call-subword-cmd #'subword-upcase)))

(global-set-key (kbd "M-c") #'my-capitalize)
(global-set-key (kbd "M-l") #'my-downcase)
(global-set-key (kbd "M-u") #'my-upcase)
;; }}

;; @see https://gist.github.com/mwfogleman/95cc60c87a9323876c6c
;; fixed to behave correctly in org-src buffers; taken from:
;; https://lists.gnu.org/archive/html/emacs-orgmode/2019-09/msg00094.html
(defun my-narrow-or-widen-dwim (&optional use-indirect-buffer)
  "If the buffer is narrowed, it widens.
Otherwise, it narrows to region or Org subtree.
If USE-INDIRECT-BUFFER is t, use `indirect-buffer' to hold widen content."
  (interactive "P")
  (cond
   ((and (not use-indirect-buffer) (buffer-narrowed-p))
    (widen))

   ((and (not use-indirect-buffer)
         (eq major-mode 'org-mode)
         (fboundp 'org-src-edit-buffer-p)
         (org-src-edit-buffer-p))
    (org-edit-src-exit))

   ;; narrow to region
   ((region-active-p)
    (narrow-to-region-indirect-buffer-maybe (region-beginning)
                                            (region-end)
                                            use-indirect-buffer))

   ;; narrow to specific org element
   ((derived-mode-p 'org-mode)
    (cond
     ((ignore-errors (org-edit-src-code) t))
     ((ignore-errors (org-narrow-to-block) t))
     ((ignore-errors (org-narrow-to-element) t))
     (t
      (org-narrow-to-subtree))))

   ((derived-mode-p 'diff-mode)
    (let* (b e)
      (save-excursion
        ;; If the (point) is already beginning or end of file diff,
        ;; the `diff-beginning-of-file' and `diff-end-of-file' return nil
        (setq b (progn (diff-beginning-of-file) (point)))
        (setq e (progn (diff-end-of-file) (point))))
      (when (and b e (< b e))
        (narrow-to-region-indirect-buffer-maybe b e use-indirect-buffer))))

   ((derived-mode-p 'prog-mode)
    (mark-defun)
    (narrow-to-region-indirect-buffer-maybe (region-beginning)
                                            (region-end)
                                            use-indirect-buffer))
   (t (error "Please select a region to narrow to"))))
;; }}

(defun my-current-string-beginning ()
  "Goto current string's beginning."
  (interactive)
  (goto-char (car (my-create-range t))))

(defun my-current-string-end ()
  "Goto current string's end."
  (interactive)
  (goto-char (1- (cdr (my-create-range t)))))

(my-comma-leader-def
  "ww" 'my-narrow-or-widen-dwim
  "sb" 'my-current-string-beginning
  "se" 'my-current-string-end
  "tr" 'my-cleanup-buffer-safe)

(my-space-leader-def
  "ii" 'my-toggle-indentation)

(provide 'init-editing)
;;; init-editing.el ends here
