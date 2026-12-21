;;; init-httpd.el --- Httpd configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'simple-httpd)

;; {{ simple-httpd setup
;; per project setup may be better
;; (setq httpd-root "/var/www")
(setq httpd-port 4444)
(defun httpd-restart-now ()
  "Restart http server."
  (interactive)
  (httpd-stop)
  (httpd-start)
  (message "http://localhost:%d/ at %s restarted"
           httpd-port httpd-root))

(defun httpd-restart-at-default-directory ()
  "Restart http server at default directory."
  (interactive)
  (setq httpd-root default-directory)
  (httpd-restart-now))
;; }}

(my-comma-leader-def
  "wrn" 'httpd-restart-now
  "wrd" 'httpd-restart-at-default-directory)

(provide 'init-httpd)
;;; init-httpd.el ends here
