;;; init-modal.el --- Shared editing commands and state policy  -*- lexical-binding: t -*-

;;; Code:

(local-require 'general)
(require-init 'init-text-object)
(setq undo-limit 8000000
      undo-strong-limit 12000000
      undo-outer-limit 48000000)

(defvar my-initial-evil-state-per-major-mode
  '((minibuffer-inactive-mode . emacs)
    (calendar-mode . emacs)
    (special-mode . emacs)
    (Info-mode . emacs)
    (term-mode . emacs)
    (sdcv-mode . emacs)
    (anaconda-nav-mode . emacs)
    (log-edit-mode . emacs)
    (vc-log-edit-mode . emacs)
    (magit-log-edit-mode . emacs)
    (erc-mode . emacs)
    (diff-mode . emacs)
    (ffip-diff-mode . normal)
    (neotree-mode . emacs)
    (gud-mode . emacs)
    (help-mode . emacs)
    (eshell-mode . emacs)
    (shell-mode . emacs)
    (agent-shell-mode . emacs)
    (vterm-mode . emacs)
    (xref--xref-buffer-mode . emacs)
    (epa-key-list-mode . emacs)
    (fundamental-mode . emacs)
    (woman-mode . emacs)
    (sr-mode . emacs)
    (profiler-report-mode . emacs)
    (dired-mode . emacs)
    (compilation-mode . emacs)
    (speedbar-mode . emacs)
    (ffip-file-mode . emacs)
    (messages-buffer-mode . normal)
    (grep-mode . normal)
    (js2-error-buffer-mode . emacs))
  "Initial editing policy.  Meow uses Motion for native Emacs keys.")

(defvar my-initial-evil-state-per-buffer-name
  '(("\\*AI " . emacs))
  "Buffer name exceptions take precedence over major modes.")

(defconst my-default-color (cons (face-background 'mode-line)
                                 (face-foreground 'mode-line)))

(defun my-show-editing-state ()
  "Indicate input method, editing state and unsaved changes."
  (let ((color (cond
                ((minibufferp) my-default-color)
                (current-input-method '("#e80074" . "#ffffff"))
                ((or (bound-and-true-p meow-insert-mode)
                     (bound-and-true-p evil-insert-state-minor-mode))
                 '("#e80000" . "#ffffff"))
                ((or (bound-and-true-p meow-motion-mode)
                     (bound-and-true-p evil-emacs-state-minor-mode))
                 '("#444488" . "#ffffff"))
                ((buffer-modified-p) '("#006fa0" . "#ffffff"))
                (t my-default-color))))
    (unless (equal (face-background 'mode-line) (car color))
      (set-face-background 'mode-line (car color)))
    (unless (equal (face-foreground 'mode-line) (cdr color))
      (set-face-foreground 'mode-line (cdr color)))))
(add-hook 'post-command-hook #'my-show-editing-state)

(defun my-rjsx-jump-tag ()
  "Wrapper of `rjsx-jump-tag'."
  (when (string-match "</?>" (string-trim (evilmi-sdk-curline)))
    (when (functionp #'rjsx-jump-tag)
      (rjsx-jump-tag))))

(with-eval-after-load 'rjsx-mode
  (my-ensure 'evil-matchit)
  (when (functionp #'evilmi-add-one-plugin-rule)
    (evilmi-add-one-plugin-rule #'rjsx-mode #'my-rjsx-jump-tag)))

(defun my-current-line-html-p (paragraph-region)
  "Test if current line in PARAGRAPH-REGION is html."
  (let* ((line (buffer-substring-no-properties (line-beginning-position)
                                               (line-end-position)))
         (re (format "^[ \t]*\\(%s\\)?[ \t]*</?[a-zA-Z]+"
                     (regexp-quote (evilnc-html-comment-start)))))
    (and (>= (point) (car paragraph-region))
         (string-match re line))))

(defun my-evilnc-comment-or-uncomment-paragraphs (&optional num)
  "Comment or uncomment NUM paragraphs which might contain html tags."
  (interactive "p")
  (my-ensure 'evil-nerd-commenter)
  (let* ((paragraph-region (evilnc--get-one-paragraph-region))
         (html-p (ignore-errors
                   (or (save-excursion
                         (sgml-skip-tag-backward 1)
                         (my-current-line-html-p paragraph-region))
                       (save-excursion
                         (sgml-skip-tag-forward 1)
                         (my-current-line-html-p paragraph-region))))))
    (if html-p (evilnc-comment-or-uncomment-html-paragraphs num)
      (evilnc-comment-or-uncomment-paragraphs num))))

(defun my-imenu-comments ()
  "Imenu display comments."
  (interactive)
  (require 'evil-nerd-commenter)
  (let ((imenu-create-index-function 'evilnc-imenu-create-index-function))
    (consult-imenu)))

(provide 'init-modal)
;;; init-modal.el ends here
