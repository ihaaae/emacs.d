;;; init-yasnippet.el --- yasnippet(text completion)  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'auto-yasnippet)
(require-package 'yasnippet)
(require-package 'yasnippet-snippets)

(autoload 'snippet-mode "yasnippet" nil)
(autoload 'dropdown-list "dropdown-list")
(autoload 'yas-minor-mode-on "yasnippet" "" t)

(my-add-auto-mode 'snippet-mode "\\.yasnippet\\'")

;; my private snippets, should be placed before enabling yasnippet
(defvar my-yasnippets-dir nil
  "The directory of my yasnippets is  \"~/my-yasnippets\".")

(add-hook 'prog-mode-hook 'yas-minor-mode-on)
(add-hook 'text-mode-hook (lambda ()
                            (unless (my-buffer-file-temp-p)
                              (yas-minor-mode-on))))

(defun my-yas-expand-from-trigger-key-hack (orig-func &rest args)
  "Tab key won't trigger yasnippet expand in org heading.
ORIG-FUNC and ARGS is used."
  (cond
   ;; skip yas expand in org heading
   ((and (eq major-mode 'org-mode)
         (string-match "^org-level-" (format "%S" (my-what-face))))
    (org-cycle))
   (t
    (apply orig-func args))))
(advice-add 'yas-expand-from-trigger-key :around #'my-yas-expand-from-trigger-key-hack)

(defun my-yas-reload-all ()
  "Compile and reload snippets.  Run the command after adding new snippets."
  (interactive)
  (yas-compile-directory (file-truename (concat my-emacs-d "snippets")))
  (yas-reload-all)
  (yas-minor-mode-on))

(defun my-yas-field-to-statement(str sep)
  "If STR=='a.b.c' and SEP=' && ', 'a.b.c' => 'a && a.b && a.b.c'."
  (let ((a (split-string str "\\.")) rlt)
    (mapconcat 'identity
               (mapcar (lambda (elem)
                         (cond
                          (rlt
                           (setq rlt (concat rlt "." elem)))
                          (t
                           (setq rlt elem)))) a)
               sep)))

(defun my-yas-camelcase-to-string-list (str)
  "Convert camelcase STR into string list."
  (let* ((case-fold-search nil)
         (rlt (replace-regexp-in-string "\\([A-Z]+\\)\\([A-Z][a-z]+\\)" "\\1 \\2"
                                        (replace-regexp-in-string "\\([A-Z]+\\)" " \\1" str t)
                                        t)))
    (split-string rlt " ")))

(defun my-yas-camelcase-to-downcase (str)
  "Change STR from camelcase to downcase."
  (let* ((l (my-yas-camelcase-to-string-list str))
         (case-fold-search nil))
    (mapconcat 'identity (mapcar (lambda (elem)
                                   (if (string-match "^[A-Z]+$" elem)
                                       elem
                                     (downcase elem)))
                                 l)
               " ")))

(defun my-yas-escape-string (s)
  "Escape string S."
  (let* ((rlt (replace-regexp-in-string "'" "\\\\'" s)))
    (setq rlt (replace-regexp-in-string "\"" "\\\\\"" rlt))
    rlt))

(defun my-read-n-from-kill-ring ()
  "Read N items from `kill-ring'."
  (let ((n (read-number "Fetch N `kill-ring' items: " 1)))
    (mapcar #'substring-no-properties
            (cl-subseq kill-ring 0
                       (min (max 0 n) (length kill-ring))))))

(defun my-yas-get-var-list-from-kill-ring ()
  "Variable name is among the `kill-ring'.  Multiple major modes supported."
  (let* ((top-kill-ring (my-read-n-from-kill-ring))
         rlt)
    (cond
     ((memq major-mode '(js-mode javascript-mode js2-mode js3-mode rjsx-mode web-mode lua-mode))
      (setq rlt (mapconcat (lambda (i) (format "'%s=', %s" (my-yas-escape-string i) i)) top-kill-ring ", ")))
     ((memq major-mode '(emacs-lisp-mode lisp-interaction-mode))
      (setq rlt (concat (mapconcat (lambda (i) (format "%s=%%s" i)) top-kill-ring ", ")
                        "\" "
                        (mapconcat (lambda (i) (format "%s" i)) top-kill-ring " "))))
     ((memq major-mode '(c-mode c++-mode))
      (setq rlt (concat (mapconcat (lambda (i) (format "%s=%%s" i)) top-kill-ring ", ")
                        "\\n\", "
                        (mapconcat (lambda (i) (format "%s" i)) top-kill-ring ", "))))
     (t (setq rlt "")))
    rlt))

(with-eval-after-load 'yasnippet
  ;; Use `yas-completing-prompt' when ONLY when "M-x yas-insert-snippet"
  ;; Thanks to capitaomorte for providing the trick.
  (defun my-yas-insert-snippet-hack (orig-func &rest args)
    "Use `yas-completing-prompt' for `yas-prompt-functions' but only here..."
    (let* ((yas-prompt-functions '(yas-completing-prompt)))
      (apply orig-func args)))
  (advice-add 'yas-insert-snippet :around #'my-yas-insert-snippet-hack)

  (when (and  my-yasnippets-dir
              (file-exists-p my-yasnippets-dir)
              (not (member my-yasnippets-dir yas-snippet-dirs)))
    (push my-yasnippets-dir yas-snippet-dirs)
    (yas-reload-all)))

;; {{ auto-yasnippet
;; Use C-q instead tab to complete snippet
;; - `aya-create' at first, input ~ to mark the thing next
;; - `aya-expand' to expand snippet
;; - `aya-open-line' to finish
(global-set-key (kbd "C-q") #'aya-open-line)
;; }}

(defun my-aya-expand ()
  "Make auto yasnippet work in `evil-mode'."
  (interactive)
  (when (my-evil-mode-p)
    (unless (eq evil-state 'insert) (evil-insert-state)))
  (call-interactively 'aya-expand))

(defun my-aya-expand-from-history ()
  "Make auto yasnippet work in `evil-mode'."
  (interactive)
  (when (my-evil-mode-p)
    (unless (eq evil-state 'insert) (evil-insert-state)))
  (call-interactively 'aya-expand-from-history))

(my-comma-leader-def
  ;; Auto Yasnippet: same keys as `my-hydra-launcher'.
  "ac" 'aya-create
  "ae" 'my-aya-expand
  "ah" 'my-aya-expand-from-history
  "ad" 'aya-delete-from-history)

(provide 'init-yasnippet)
;;; init-yasnippet.el ends here
