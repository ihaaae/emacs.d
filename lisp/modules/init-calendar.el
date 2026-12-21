;;; init-calendar.el --- Calendar configuration  -*- lexical-binding: t -*-

;;; Code:

;; {{ calendar setup
(with-eval-after-load 'calendar
  ;; show holiday marker in calendar
  (setq calendar-mark-holidays-flag t)
                                        ; show current month's holiday in different window
  (setq calendar-view-holidays-initially-flag t))

(defvar holiday-nsw-holidays
  (mapcar #'purecopy
          '((holiday-fixed 1 1 "NSW: New Year's Day")
            (holiday-fixed 1 26 "NSW: Australia Day")
            (holiday-fixed 4 25 "NSW: ANZAC Day")
            (holiday-float 5 1 2 "NSW: King's Birthday")
            (holiday-float 9 1 1 "NSW: Labour Day")
            (holiday-fixed 12 25 "NSW: Christmas Day")
            (holiday-fixed 12 26 "NSW: Boxing Day")))
  "NSW public holidays.")

(defun my-china-calendar (&optional arg)
  "Open Chinese Lunar calendar with ARG."
  (interactive "P")
  (unless (featurep 'cal-china-x) (local-require 'cal-china-x))
  (let* ((cal-china-x-important-holidays cal-china-x-chinese-holidays)
         (cal-china-x-general-holidays '((holiday-lunar 1 15 "元宵节")
                                         (holiday-fixed 6 1 "儿童节")
                                         (holiday-lunar 7 7 "七夕节")
                                         (holiday-lunar 9 9 "重阳节")
                                         (holiday-lunar 12 8 "腊八节")))
         (calendar-holidays (append holiday-local-holidays
                                    cal-china-x-important-holidays
                                    cal-china-x-general-holidays)))
    (calendar arg)))
;; }}

(evil-set-initial-state 'calendar-mode 'emacs)
(add-to-list 'my-linum-inhibit-modes 'calendar-mode)
(with-eval-after-load 'init-shackle
  (add-to-list 'shackle-rules '("*Calendar*" :select t :size 0.3 :align below)))

(defun my-today-is-weekend-p ()
  "Test if today is weekend."
  (let ((day (format-time-string "%u")))
    (or (string= day "6") (string= day "7"))))

(provide 'init-calendar)
;;; init-calendar.el ends here
