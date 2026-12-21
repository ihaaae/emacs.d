;;; init-ibuffer.el --- buffer setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(with-eval-after-load 'ibuffer
  ;; Use human readable Size column instead of original one
  (define-ibuffer-column size-h
    (:name "Size" :inline t)
    (let* ((buf-size (buffer-size)))
      (cond
       ((>= buf-size 1000000)
        (format "%7.1fM" (/ buf-size 1000000.0)))
       ((>= buf-size 1000)
        (format "%7.1fk" (/ buf-size 1000.0)))
       (t
        (format "%8d" buf-size)))))

  (setq ibuffer-expert t
        ibuffer-show-empty-filter-groups nil
        ibuffer-display-summary nil)

  (setq ibuffer-saved-filter-groups
        (quote (("default"
                 ("code" (or (mode . emacs-lisp-mode)
                             (mode . cperl-mode)
                             (mode . c-mode)
                             (mode . java-mode)
                             (mode . idl-mode)
                             (mode . web-mode)
                             (mode . lisp-mode)
                             (mode . js2-mode)
                             (mode . c++-mode)
                             (mode . lua-mode)
                             (mode . cmake-mode)
                             (mode . ruby-mode)
                             (mode . css-mode)
                             (mode . objc-mode)
                             (mode . sql-mode)
                             (mode . python-mode)
                             (mode . php-mode)
                             (mode . sh-mode)
                             (mode . json-mode)
                             (mode . scala-mode)
                             (mode . go-mode)
                             (mode . erlang-mode)))

                 ("dired" (or (mode . dired-mode)
                              (mode . sr-mode)))

                 ("erc" (mode . erc-mode))

                 ("planner" (or (name . "^\\*Calendar\\*$")
                                (name . "^diary$")
                                (mode . muse-mode)
                                (mode . org-mode)
                                (mode . org-agenda-mode)))

                 ("emacs" (or (name . "^\\*scratch\\*$")
                              (name . "^\\*Messages\\*$")))))))
  (defun my-ibuffer-mode-hook-setup ()
    (unless (eq ibuffer-sorting-mode 'filename/process)
      (ibuffer-do-sort-by-filename/process))
    (ibuffer-switch-to-saved-filter-groups "default"))

  (add-hook 'ibuffer-mode-hook #'my-ibuffer-mode-hook-setup)

  ;; Modify the default ibuffer-formats
  (setq ibuffer-formats
        '((mark modified read-only " "
                (name 18 24 :left :elide)
                " "
                (size-h 9 -1 :right)
                " "
                (mode 16 16 :left :elide)
                " "
                filename-and-process)))

  (setq ibuffer-filter-group-name-face 'font-lock-doc-face))

(global-set-key (kbd "C-x C-b") #'ibuffer)

(defalias 'list-buffers 'ibuffer)

(defun my-kill-all-but-current-buffer ()
  "Kill all other buffers, but not current buffer."
  (interactive)
  (dolist (buf (buffer-list))
    (unless (eq buf (current-buffer))
      (kill-buffer buf))))

;; midnight mode purges buffers which haven't been displayed in 3 days
(my-run-with-idle-timer 4 #'midnight-mode)

(global-set-key (kbd "C-x C-b") 'ibuffer)
(global-set-key (kbd "C-x b") 'ibuffer)

(provide 'init-ibuffer)
;;; init-ibuffer.el ends here
