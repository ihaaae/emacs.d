;;; init-pdf.el --- PDF setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

;; run "M-x pdf-tool-install" at debian and open pdf in GUI Emacs
(require-package 'pdf-tools)

(defvar my-pdf-view-from-history nil
  "PDF view FROM history as a list of PDF path and page strings.")

(defvar my-pdf-view-to-history nil
  "PDF view TO history as a list of PDF path and page strings.")

(defun my-pdf-view-goto-page (page)
  "Go to pdf file's specific PAGE."
  (cond
   ((eq major-mode 'pdf-view-mode)
    (pdf-view-goto-page page))
   (t
    (doc-view-goto-page page))))

(defun my-focus-on-pdf-window-then-back (fn)
  "Focus on pdf window and call function FN then move focus back."
  (let* ((pdf-window (cl-find-if (lambda (w)
                                   (let ((file (buffer-file-name (window-buffer w))))
                                     (and file (string= (file-name-extension file) "pdf"))))
                                 (my-visible-window-list)))
         pdf-file
         (original-window (get-buffer-window)))
    (when (and pdf-window (setq pdf-file (buffer-file-name (window-buffer pdf-window))))
      ;; select pdf-window
      (select-window pdf-window)
      ;; do something
      (funcall fn pdf-file)
      ;; back home
      (select-window original-window))))

(defun my-list-windows-in-frame (&optional frame)
  "List windows in FRAME."
  (window-list frame 0 (frame-first-window frame)))

(defun my-visible-window-list ()
  "Visible window list."
  (cl-mapcan #'my-list-windows-in-frame (visible-frame-list)))

(defmacro my-push-if-uniq (item items)
  "Push ITEM into ITEMS if it's unique."
  `(unless (member ,item ,items) (push ,item ,items)))

(my-run-with-idle-timer 2 (lambda () (require 'pdf-view)))

;; {{ grep pdf
(defvar my-pdfgrep-program "pdfgrep"
  "Pdf grep program.")

(defvar my-pdfgrep-options "-H -n"
  "Pdf grep program options.")

(defvar my-pdfgrep-ignore-case t
  "Ignore case when grepping pdf.")

(defun my-pdfgrep-in-directory ()
  "Grep pdf files in current or specific directory."
  (interactive)
  (let* ((root (read-directory-name "Directory: "))
         (default-directory root)
         (case-fold-search t)
         (keyword (read-from-minibuffer "Keyword: " (thing-at-point 'symbol)))
         (cmd (format "%s %s %s -r %s"
                      my-pdfgrep-program
                      my-pdfgrep-options
                      (if my-pdfgrep-ignore-case "-i" "")
                      keyword))
         (lines (split-string (shell-command-to-string cmd) "[\r\n]+" t))
         path
         page
         text
         cands
         selected)
    (cond
     ((and lines (> (length lines) 0))
      (dolist (line lines)
        (when (string-match "^\\(.+\\.pdf\\):\\([0-9]+\\):\\(.*\\)$" line)
          (setq path (match-string 1 line))
          (setq page (match-string 2 line))
          (setq text (match-string 3 line))
          (push (cons (format "%s:%s: %s"
                              (file-name-base path)
                              page
                              (string-trim text))
                      (list path (string-to-number page) text))
                cands)))
      (setq cands (nreverse cands))
      (when (setq selected (completing-read (format "Grep in %s:" root)
                                            cands))
        (setq selected (cdr (assoc selected cands)))
        (find-file (nth 0 selected))
        (pdf-view-goto-page (nth 1 selected))
        (my-ensure 'pdf-isearch)
        (pdf-isearch-hl-matches nil (pdf-isearch-search-page keyword) t)))

     (t
      (message "Found nothing.")))))
;; }}

;; {{ pdf
(defun my-open-pdf-from-history ()
  "Open pdf and go to page from history."
  (interactive)
  (let* ((link (completing-read "Open pdf:::page: " my-pdf-view-from-history)))
    (unless (string-empty-p link)
      (let* ((items (split-string link ":::"))
             (pdf-page (string-to-number (nth 1 items))))
        (my-ensure 'org)
        (my-focus-on-pdf-window-then-back
         (lambda (pdf-file)
           (my-pdf-view-goto-page pdf-page)))))))

(defun my-open-pdf-scroll-or-next-page (&optional n)
  "Open pdf, scroll or go to next N page."
  (interactive "p")
  (my-focus-on-pdf-window-then-back
   (lambda (pdf-file)
     (ignore pdf-file)
     (pdf-view-scroll-up-or-next-page n))))

(defun my-open-pdf-scroll-or-previous-page (&optional n)
  "Open pdf, scroll or go to previous N page."
  (interactive "p")
  (my-focus-on-pdf-window-then-back
   (lambda (pdf-file)
     (ignore pdf-file)
     (pdf-view-scroll-down-or-previous-page n))))

(defun my-open-pdf-next-page (&optional n)
  "Open pdf, go to next N page."
  (interactive "p")
  (my-focus-on-pdf-window-then-back
   (lambda (pdf-file)
     (ignore pdf-file)
     (pdf-view-next-page n))))

(defun my-open-pdf-previous-page (&optional n)
  "Open pdf, go to previous N page."
  (interactive "p")
  (my-focus-on-pdf-window-then-back
   (lambda (pdf-file)
     (ignore pdf-file)
     (pdf-view-previous-page n))))

(defun my-open-pdf-goto-page (&optional n)
  "Open pdf and go to page N.
Org node property PDF_PAGE_OFFSET is used to calculate physical page number."
  (interactive "p")
  (let* ((page-offset (org-entry-get (point) "PDF_PAGE_OFFSET")))
    (setq page-offset (if page-offset (string-to-number page-offset) 0))
    (unless n (setq n 1))
    (setq n (+ n page-offset))
    (my-focus-on-pdf-window-then-back
     (lambda (pdf-file)
       (ignore pdf-file)
       (pdf-view-goto-page n)))))

(defun my-navigate-in-pdf ()
  "Navigate in PDF."
  (interactive)
  (my-setup-extra-keymap '(("k" my-open-pdf-scroll-or-previous-page)
                           ("j" my-open-pdf-scroll-or-next-page)
                           ("p" my-open-pdf-previous-page)
                           ("n" my-open-pdf-next-page)
                           ("g" (my-open-pdf-goto-page (read-number "Page number: " 1)))
                           ("f" my-open-pdf-from-history))
                         "PDF: [k]up [j]down [p]revious-page [n]ext-page [g]oto [f]rom-history [q]uit"
                         nil))
;; }}

(add-to-list 'my-linum-inhibit-modes 'pdf-view-mode)

(with-eval-after-load 'init-org
  (with-eval-after-load 'org
    ;; {{ org pdf link
    (defun my-org-docview-open-hack (orig-func &rest args)
      (ignore orig-func)
      (let ((link (car args)) path page pdf-from-page)
        (string-match "\\(.*?\\)\\(?:::\\([0-9]+\\)\\)?$" link)
        (setq path (match-string 1 link))
        (setq page (and (match-beginning 2)
                        (string-to-number (match-string 2 link))))

        ;; record FROM
        (my-focus-on-pdf-window-then-back
         (lambda (pdf-file)
           (when (and page (string= (file-name-base pdf-file) (file-name-base path)))
             ;; select pdf-window
             (when (and (memq major-mode '(doc-view-mode pdf-view-mode))
                        (setq pdf-from-page
                              (if (eq major-mode 'pdf-view-mode)
                                  (pdf-view-current-page)
                                (doc-view-current-page)))
                        (> (abs (- page pdf-from-page)) 2))
               (my-push-if-uniq (format "%s:::%s" pdf-file pdf-from-page) my-pdf-view-from-history)))))
        ;; open pdf file
        (org-open-file path 1)
        (when page
          ;; record TO
          (my-push-if-uniq (format "%s:::%s" path page) my-pdf-view-to-history)
          ;; goto page
          (my-pdf-view-goto-page page))))
    (advice-add 'org-docview-open :around #'my-org-docview-open-hack))
    ;; }}

  ;; Keep the original activation point: binding `; g' in all Org buffers
  ;; would shadow the `; g h' browser shortcut.
  (with-eval-after-load 'org-mode
    (general-create-definer my-org-leader-def
      :prefix ";"
      :non-normal-prefix "M-;"
      :states '(normal motion visual)
      :keymaps 'org-mode-map)

    (my-org-leader-def
     "f" 'my-navigate-in-pdf
     "g" 'my-open-pdf-goto-page)))

(provide 'init-pdf)
;;; init-pdf.el ends here
