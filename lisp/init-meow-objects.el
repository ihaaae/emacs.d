;;; init-meow-objects.el --- Meow things and surrounds  -*- lexical-binding: t -*-

(require 'meow)
(require 'init-text-object)

(defconst my-meow-brackets '(("(" . ")") ("[" . "]") ("{" . "}") ("<" . ">")))

(defun my-meow-pair-bounds (pair &optional inner)
  "Find the nearest enclosing PAIR, excluding delimiters if INNER.
Count nested pairs; match symmetric delimiters in order on this line."
  (save-excursion
    (save-match-data
      (let* ((pos (point)) (left (car pair)) (right (cdr pair))
             (same (equal left right))
             (structural (and (not same) (derived-mode-p 'prog-mode)))
             (limit (if same (line-end-position) (point-max)))
             ;; Count plain nested calls inside $(...), JSON.stringify(...), etc.
             (plain (car (rassoc right my-meow-brackets)))
             (tokens (regexp-opt (delq nil (list left right plain))))
             (case-fold-search nil)
             stack bounds)
        (goto-char (if same (line-beginning-position) (point-min)))
        (while (and (not bounds) (or stack (<= (point) pos))
                    (re-search-forward tokens limit t))
          (let ((beg (match-beginning 0)) (token (match-string-no-properties 0)))
            (unless (save-excursion
                      (goto-char beg)
                      (or (and structural (nth 8 (syntax-ppss)))
                          (cl-oddp (skip-chars-backward "\\\\"))))
              (if (and (equal token right) (or stack (not same)))
                  (let ((start (pop stack)))
                    (when (and start (<= start pos) (< pos (point)))
                      (setq bounds (if inner
                                       (cons (+ start (length left)) beg)
                                     (cons start (point))))))
                (push (and (equal token left) beg) stack)))))
        bounds))))

(defun my-meow-shortest-pair (pairs inner)
  "Return the shortest enclosing range among PAIRS, optionally INNER."
  (let (best)
    (dolist (pair pairs best)
      (let ((range (my-meow-pair-bounds pair inner)))
        (when (and range (or (not best) (< (- (cdr range) (car range))
                                           (- (cdr best) (car best)))))
          (setq best range))))))

(defun my-meow-object-bounds (key inner)
  "Return Meow bounds for KEY, selecting the inside if INNER."
  (pcase key
    (?G (my-meow-shortest-pair my-meow-brackets inner))
    (?i (my-meow-shortest-pair '(("'" . "'") ("\"" . "\"")) inner))
    (?f (pcase (my-evil-path-extract-region)
          (`(,a ,b ,c ,d) (if inner (cons b c) (cons a d)))))
    (?V (pcase-let ((`(,beg ,end) (my-statement-bounds inner)))
          (cons beg end)))
    (?L (save-excursion
          (beginning-of-line)
          (when inner (skip-chars-forward " "))
          (let ((beg (point)))
            (end-of-line)
            (when inner (skip-chars-backward " " beg))
            (cons beg (point)))))
    (?R (my-meow-pair-bounds '("{{" . "}}") inner))
    (_ (let ((s (char-to-string key))) (my-meow-pair-bounds (cons s s) inner)))))

(dolist (entry '((?G . my-bracket) (?f . my-path) (?V . my-statement)
                 (?i . my-quote) (?L . my-line) (?R . my-template)
                 (?= . my-equals) (?| . my-pipe) (?/ . my-slash)))
  (let ((key (car entry)) (thing (cdr entry)))
    (meow-thing-register thing
                         (lambda () (my-meow-object-bounds key t))
                         (lambda () (my-meow-object-bounds key nil)))
    (setf (alist-get key meow-char-thing-table) thing)))

(defun my-meow-surround-pair (key)
  "Return the delimiters for KEY in this major mode."
  (or (and (derived-mode-p 'org-mode) (eq key ?\[) '("[[" . "]]"))
      (and (derived-mode-p 'emacs-lisp-mode)
           (alist-get key '((?\( "( " . ")") (?` "`" . "'"))))
      (and (derived-mode-p 'js-mode 'typescript-mode 'web-mode)
           (alist-get key '((?j "JSON.stringify(" . ")") (?> "(e) => " . "(e)"))))
      (and (eq key ?$) (derived-mode-p 'prog-mode)
           (if (derived-mode-p 'sh-mode) '("$(" . ")") '("${" . "}")))
      (alist-get key '((?\( "( " . " )") (?\[ "[ " . " ]") (?{ "{ " . " }")
                       (?b "(" . ")") (?B "{" . "}") (?# "#{" . "}")))
      (let ((s (char-to-string key)))
        (or (assoc s my-meow-brackets) (rassoc s my-meow-brackets) (cons s s)))))

(defun my-meow-surround-edit (beg end left-size right-size pair)
  "Replace LEFT-SIZE and RIGHT-SIZE characters at BEG and END with PAIR."
  (atomic-change-group
    (save-excursion
      (goto-char end)
      (delete-region (- end right-size) end)
      (insert (cdr pair))
      (goto-char beg)
      (delete-region beg (+ beg left-size))
      (insert (car pair))))
  (when (region-active-p) (meow-cancel-selection)))

(defun my-meow-surround-add (key)
  "Wrap the active selection with the pair specified by KEY."
  (interactive "*cSurround with: ")
  (unless (region-active-p) (user-error "Select text to surround"))
  (my-meow-surround-edit (region-beginning) (region-end) 0 0 (my-meow-surround-pair key)))

(defun my-meow-surround-replace (old new)
  "Replace the enclosing OLD pair with NEW, or remove it if NEW is nil."
  (interactive "*cReplace surround: \ncWith: ")
  (let* ((pair (my-meow-surround-pair old))
         ;; Match unpadded brackets too, even when OLD inserts spaces.
         (plain (assoc (string-trim (car pair)) my-meow-brackets))
         (bounds (my-meow-pair-bounds (or plain pair))))
    (unless bounds (user-error "No enclosing %c pair" old))
    (when (and plain (not (equal plain pair))
               (not (equal bounds (my-meow-pair-bounds pair))))
      (setq pair plain))
    (my-meow-surround-edit (car bounds) (cdr bounds)
                           (length (car pair)) (length (cdr pair))
                           (if new (my-meow-surround-pair new) '("" . "")))))

(defun my-meow-surround-delete (key)
  "Remove the enclosing pair specified by KEY."
  (interactive "*cDelete surround: ")
  (my-meow-surround-replace key nil))

(provide 'init-meow-objects)
;;; init-meow-objects.el ends here
