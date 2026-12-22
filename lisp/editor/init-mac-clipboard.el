;;; init-mac-clipboard.el --- Mac selection editing  -*- lexical-binding: t -*-

;;; Code:

(require 'rect)

(defvar evil-state)
(defvar evil-visual-selection)
(defvar evil-visual-beginning)
(defvar evil-visual-end)
(declare-function evil-expand "evil-common")
(declare-function evil-adjust-cursor "evil-common")
(declare-function evil-start-undo-step "evil-common")
(declare-function evil-end-undo-step "evil-common")
(declare-function evil-normal-state "evil-states")

(defmacro my-mac-with-undo-step (&rest body)
  "Keep BODY separate from surrounding typing, even after leaving Insert."
  (declare (indent 0) (debug t))
  `(let ((grouping (and (bound-and-true-p evil-local-mode)
                        (eq evil-state 'insert) (bound-and-true-p evil-undo-list-pointer))))
     (when grouping (evil-end-undo-step))
     (undo-boundary)
     (unwind-protect (progn ,@body)
       (undo-boundary)
       (when grouping (evil-start-undo-step)))))

(defun my-mac-clipboard--read ()
  "Read plain text, never a cached kill or an image conversion."
  (let ((text (if (eq window-system 'mac)
                  (gui-get-selection 'CLIPBOARD 'NSStringPboardType)
                (or (gui-get-selection 'CLIPBOARD 'UTF8_STRING)
                    (and (eq window-system 'pgtk)
                         (gui-get-selection 'CLIPBOARD 'text/plain\;charset=utf-8))))))
    (unless (and (stringp text) (> (length text) 0))
      (user-error "Clipboard contains no text"))
    (substring-no-properties text)))

(defun my-mac-clipboard--write (text)
  "Publish TEXT before recording a kill, without exporting it twice."
  (unless (and (> (length text) 0) (gui-set-selection 'CLIPBOARD text))
    (user-error "Could not copy selection"))
  (let ((interprogram-cut-function nil)
        (save-interprogram-paste-before-kill nil))
    (kill-new text)))

(defun my-mac-clipboard--check-writable (beg end)
  "Check BEG through END before a cut can overwrite the clipboard."
  (while (< beg end)
    (when (get-char-property beg 'read-only)
      (signal 'text-read-only nil))
    (setq beg (next-single-char-property-change beg 'read-only nil end))))

(defun my-mac-clipboard--edit (beg end rectangle text)
  "Replace BEG to END with TEXT, or delete if nil.  Return the new point.
For RECTANGLE, edit each row and use the first row for point."
  (if rectangle
      (let (destination)
        (apply-on-rectangle
         (lambda (left right)
           (if text
               (string-rectangle-line left right text t)
             (delete-rectangle-line left right nil))
           (unless destination (setq destination (point))))
         beg end)
        destination)
    (goto-char beg)
    (delete-region beg end)
    (when text (insert text))
    (point)))

(defun my-mac-clipboard--run (action)
  "Apply ACTION to a contracted Evil selection or an Emacs region."
  (let* ((state (and (bound-and-true-p evil-local-mode)
                     (bound-and-true-p evil-state)))
         (visual (eq state 'visual))
         (selected (or visual (use-region-p)))
         (rectangle (if visual (eq evil-visual-selection 'block)
                      (and selected rectangle-mark-mode)))
         (bounds (cond
                  ((and visual rectangle) (evil-expand (mark) (point) 'block))
                  (visual (list (marker-position evil-visual-beginning)
                                (marker-position evil-visual-end)))
                  (selected (list (min (point) (mark)) (max (point) (mark))))
                  ((eq action 'paste) (list (point) (point)))
                  (t (user-error "No selection"))))
         (beg (car bounds))
         (end (cadr bounds))
         (text (and (eq action 'paste) (my-mac-clipboard--read)))
         (destination beg))
    (unless (eq action 'copy) (barf-if-buffer-read-only))
    (when (and rectangle text (string-match-p "[\r\n]" text))
      (user-error "Rectangle paste requires one line"))
    (when (and rectangle (memq action '(copy cut)))
      (apply-on-rectangle
       (lambda (left right)
         (move-to-column left)
         (when (<= (line-beginning-position) beg)
           (setq destination (point)))
         (when (eq action 'cut)
           (my-mac-clipboard--check-writable
            (point) (progn (move-to-column right) (point)))))
       beg end))
    (when (memq action '(copy cut))
      (when (and (eq action 'cut) (not rectangle))
        (my-mac-clipboard--check-writable beg end))
      (my-mac-clipboard--write
       (if rectangle
           (mapconcat #'substring-no-properties (extract-rectangle beg end) "\n")
         (buffer-substring-no-properties beg end))))
    (unless (eq action 'copy)
      (cond
       ((and text (not selected) (eq state 'normal) (string-suffix-p "\n" text))
        (setq beg (line-beginning-position) end beg))
       ((and text visual (eq evil-visual-selection 'line)
             (< end (point-max)) (not (string-suffix-p "\n" text)))
        (setq text (concat text "\n"))))
      (let ((deactivate-mark nil))
        (my-mac-with-undo-step
          (save-excursion
            (atomic-change-group
              (setq destination (my-mac-clipboard--edit beg end rectangle text)))))))
    (when (or visual (not (eq action 'copy)))
      (if visual (evil-normal-state) (deactivate-mark))
      (goto-char destination)
      (when (memq state '(visual normal)) (evil-adjust-cursor)))))

(defun my-mac-copy ()
  "Copy the selection to the system clipboard and kill ring."
  (interactive)
  (my-mac-clipboard--run 'copy))

(defun my-mac-cut ()
  "Copy the selection, then remove it."
  (interactive)
  (my-mac-clipboard--run 'cut))

(defun my-mac-paste ()
  "Insert clipboard text at point or replace the selection."
  (interactive)
  (my-mac-clipboard--run 'paste))

(defun my-mac-delete-selection ()
  "Remove the selection without changing the clipboard or kill ring."
  (interactive)
  (my-mac-clipboard--run 'delete))

(provide 'init-mac-clipboard)
;;; init-mac-clipboard.el ends here
