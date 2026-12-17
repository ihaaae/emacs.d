;;; init-meow-pinyin.el --- Pinyin initials for Meow find and till -*- lexical-binding: t; -*-

(require 'meow)
(require 'pinyinlib)

(defun my-meow-pinyin-regexp (ch)
  "Match CH, its simplified Chinese initials or equivalent punctuation."
  (if (eq ch ?\r) "\n" (pinyinlib-build-regexp-char ch)))

(defun my-meow-pinyin-move (regexp n till)
  "Move to the Nth REGEXP match, stopping short for TILL."
  (let ((case-fold-search nil) (start (point)))
    (unless (if (> n 0) (eobp) (bobp))
      (when till (forward-char (if (> n 0) 1 -1)))
      (if (re-search-forward regexp nil t n)
          (progn
            (when till (forward-char (if (< n 0) 1 -1)))
            (point))
        ;; Numeric expansion reads point even when the search failed.
        (goto-char start)
        nil))))

(defun my-meow-pinyin-select (type n ch expand)
  "Select the Nth CH with Meow's TYPE and EXPAND semantics."
  (let* ((regexp (my-meow-pinyin-regexp ch))
         (till (eq type 'till))
         (end (save-mark-and-excursion (my-meow-pinyin-move regexp n till))))
    (if (not end)
        (message "char %c not found" ch)
      (meow--select (meow--make-selection (cons 'select type) (point) end expand) t)
      ;; Beacon reads the original character, not the matched ideograph.
      (if till (setq meow--last-till ch) (setq meow--last-find ch))
      ;; Expansion uses point; the hints use the returned display position.
      (meow--maybe-highlight-num-positions
       (cons (lambda () (my-meow-pinyin-move regexp -1 till))
             (lambda ()
               (when (my-meow-pinyin-move regexp 1 till)
                 (meow--hack-cursor-pos (point)))))))))

(defun my-meow-pinyin-find (n ch &optional expand)
  (my-meow-pinyin-select 'find n ch expand))

(defun my-meow-pinyin-till (n ch &optional expand)
  (my-meow-pinyin-select 'till n ch expand))

(advice-add 'meow-find :override #'my-meow-pinyin-find)
(advice-add 'meow-till :override #'my-meow-pinyin-till)

(defun my-meow-pinyin-beacons (ch till)
  "Place Meow beacons for CH in the secondary selection, offset for TILL."
  (save-restriction
    (meow--narrow-secondary-selection)
    (let* ((case-fold-search nil)
           (orig (point))
           (forward (meow--direction-forward-p))
           (step (if forward 1 -1))
           (regexp (my-meow-pinyin-regexp ch)))
      (save-mark-and-excursion
        (goto-char (if forward (point-min) (point-max)))
        (while (re-search-forward regexp nil t step)
          (let* ((pos (if till (- (point) step) (point)))
                 (cursor (if forward (meow--hack-cursor-pos pos) pos)))
            ;; The overlay occupies [cursor, cursor + 1), not the match itself.
            (when (and (/= pos orig) (<= (point-min) cursor) (< cursor (point-max)))
              (meow--beacon-add-overlay-at-point cursor)))))))
  (meow--beacon-shrink-selection))

(defun my-meow-pinyin-find-beacons ()
  (my-meow-pinyin-beacons meow--last-find nil))

(defun my-meow-pinyin-till-beacons ()
  (my-meow-pinyin-beacons meow--last-till t))

(advice-add 'meow--add-beacons-for-find :override #'my-meow-pinyin-find-beacons)
(advice-add 'meow--add-beacons-for-till :override #'my-meow-pinyin-till-beacons)

(provide 'init-meow-pinyin)
;;; init-meow-pinyin.el ends here
