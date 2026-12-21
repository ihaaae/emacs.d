;;; init-contacts.el --- Contacts configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'bbdb)

(autoload 'gmail2bbdb-import-file "gmail2bbdb" "" t)

;; {{ bbdb setup
(defun my-message-mode-hook-setup ()
  "Email composing set up."
  (bbdb-initialize 'message)
  (bbdb-initialize 'gnus)
  (local-set-key (kbd "TAB") 'bbdb-complete-name))

(with-eval-after-load 'gmail2bbdb
  ;; import Gmail contacts in vcard format into bbdb
  (setq gmail2bbdb-bbdb-file "~/.bbdb")
  (setq gmail2bbdb-exclude-people-without-name t))
;; }}

(with-eval-after-load 'init-gnus
  (add-hook 'message-mode-hook #'my-message-mode-hook-setup))

(provide 'init-contacts)
;;; init-contacts.el ends here
