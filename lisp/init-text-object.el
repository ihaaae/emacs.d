;;; init-text-object.el --- Path and statement bounds  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

;; Examples:
;;   /home/user/main.cpp
;;   "/home/user/main.cpp"
;;   open /home/user/main.cpp, please
;;   ../src/main.cpp
;;   C:\hello\world\test.exe
;;   https://google.com/
;;   https://google.com///
;;

(defun my-evil-path-not-path-char (ch)
  "Return non-nil if CH is a path token boundary."
  (or (null ch)
      (memq ch '(?\s ?\t ?\n ?\r
                     ?\" ?'
                     ?< ?>
                     ?\( ?\)
                     ?\[ ?\]
                     ?` ?{ ?}
                     ?= ?,
                     ?:
                     ?： ?， ?。 ?、 ?； ?“ ?” ?‘ ?’))))

(defun my-evil-path-is-separator-char (ch)
  "Return non-nil if CH is a path separator."
  (memq ch '(?/ ?\\)))

(defun my-evil-path--trim-end (begin end)
  "Remove trailing punctuation from region [BEGIN, END)."
  (while (and (> end begin)
              (memq (char-before end)
                    '(?, ?. ?\; ?。 ?， ?、 ?；)))
    (setq end (1- end)))
  end)

(defun my-evil-path--expand-scheme (begin)
  "If BEGIN is preceded by a scheme, expand BEGIN to include it.
Return the new BEGIN."
  (save-excursion
    (goto-char begin)
    (let ((p begin))
      (when (and (> p (point-min))
                 (eq (char-before p) ?:)
                 (memq (char-after p) '(?/ ?\\)))
        (let ((q (1- p)))
          (while (and (> q (point-min))
                      (let ((c (char-before q)))
                        (or (and (>= c ?a) (<= c ?z))
                            (and (>= c ?A) (<= c ?Z)))))
            (setq q (1- q)))
          (when (< q (1- p))
            (setq p q))))
      p)))

(defun my-evil-path--candidate-from-token (begin end)
  "Extract a path candidate from token [BEGIN, END).

Return (PATH-BEGIN FILENAME-BEGIN FILENAME-END PATH-END).
All positions use exclusive END convention.

Return nil if the token does not contain a valid path."
  (let* ((path-end (my-evil-path--trim-end begin end))
         (last-separator nil)
         (pos begin))

    ;; Find the last path separator.
    (while (< pos path-end)
      (when (my-evil-path-is-separator-char
             (char-after pos))
        (setq last-separator pos))
      (setq pos (1+ pos)))

    (when last-separator
      (let* ((trailing-separator
              (= (1+ last-separator) path-end))
             (filename-end
              (if trailing-separator
                  last-separator
                path-end))
             (filename-separator
              (if trailing-separator
                  ;; Find the separator before trailing separators.
                  (let ((p (1- last-separator)))
                    (while (and (>= p begin)
                                (not (my-evil-path-is-separator-char
                                      (char-after p))))
                      (setq p (1- p)))
                    (and (>= p begin) p))
                last-separator))
             (filename-begin
              (and filename-separator
                   (1+ filename-separator)))
             (real-begin
              (my-evil-path--expand-scheme begin)))

        ;; A valid path must contain a non-empty filename.
        (when (and filename-begin
                   (< filename-begin filename-end))
          (list real-begin
                filename-begin
                filename-end
                path-end))))))

(defun my-evil-path--distance (pos begin end)
  "Calculate distance from POS to interval [BEGIN, END)."
  (cond
   ((< pos begin)
    (- begin pos))
   ((>= pos end)
    (- pos end))
   (t
    0)))

(defun my-evil-path-extract-region ()
  "Find the nearest file path around point.

Return (PATH-BEGIN FILENAME-BEGIN FILENAME-END PATH-END).
All positions use [BEGIN, END) convention.

Return nil if no path is found."
  (let ((origin (point))
        best
        best-distance)

    (save-excursion
      (goto-char (point-min))

      ;; Scan the buffer token by token.
      (while (< (point) (point-max))
        (if (my-evil-path-not-path-char (char-after))
            ;; Skip token boundaries.
            (forward-char 1)

          ;; Beginning of a token.
          (let ((token-begin (point)))

            ;; Move to the end of this token.
            (while (and (< (point) (point-max))
                        (not (my-evil-path-not-path-char
                              (char-after))))
              (forward-char 1))

            ;; Extract candidate.
            (let ((candidate
                   (my-evil-path--candidate-from-token
                    token-begin
                    (point))))

              (when candidate
                (let ((distance
                       (my-evil-path--distance
                        origin
                        (nth 0 candidate)
                        (nth 3 candidate))))

                  ;; Keep the nearest path.
                  ;; On equal distance, prefer the earlier path.
                  (when (or (null best-distance)
                            (< distance best-distance))
                    (setq best candidate
                          best-distance distance))))))))

      best)))

(defun my-statement-bounds (&optional inner)
  "Return (BEGIN END) for the current line without indentation.
With INNER, skip through the first equals sign and omit a final semicolon."
  (let ((begin (line-beginning-position))
        (end (line-end-position)))
    (when inner
      (save-excursion
        (goto-char begin)
        (skip-chars-forward "^=" end)
        (when (< (point) end) (setq begin (1+ (point)))))
      (when (eq (char-before end) ?\;) (setq end (1- end))))
    (list (my-skip-white-space begin 1) end)))

(provide 'init-text-object)
;;; init-text-object.el ends here
