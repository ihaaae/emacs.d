;;; init-pomodoro.el --- Pomodoro configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'tmr)

;; {{ use tmr for pomodoro
(with-eval-after-load 'tmr
  (when my-wsl-p
    (remove-hook 'tmr-timer-finished-functions #'tmr-notification-notify))
  ;; Show timer in the mode line
  (tmr-mode-line-mode 1))
;; }}

(defconst my-pomodoro-launcher-heads
  '(("s1" (tmr 15 "Tiny task") "Pomodoro tiny task")
    ("s2" (tmr 25 "Standard task") "Pomodoro task")
    ("st" tmr-cancel "Pomodoro stop")
    ("sp" tmr-toggle-pause "Pomodoro pause")
    ("sb" (tmr 5 "Break") "Pomodoro break")))

(provide 'init-pomodoro)
;;; init-pomodoro.el ends here
