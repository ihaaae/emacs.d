;;; init-macos.el --- Mac editing keys on Mac Port and Linux  -*- lexical-binding: t -*-

;;; Code:

(require 'cl-lib)
(require 'init-mac-clipboard)

(defvar evil-state)
(defvar evil-visual-selection)
(defvar evil-visual-beginning)
(defvar evil-visual-end)
(defvar my-mac-keys-mode)

(defun my-mac--state ()
  (if (bound-and-true-p evil-local-mode) evil-state 'emacs))

(defun my-mac--frame-p ()
  (let ((ws (window-system (selected-frame))))
    (or (eq ws 'mac)
        (and (eq system-type 'gnu/linux) (memq ws '(pgtk x))))))

(defun my-mac--context-p ()
  (and my-mac-keys-mode (my-mac--frame-p)
       (not (or (minibufferp) overriding-terminal-local-map overriding-local-map
                (length> (bound-and-true-p mac-ts-active-input-string) 0)
                (bound-and-true-p isearch-mode) (bound-and-true-p company-candidates)))
       (memq (my-mac--state) '(normal insert visual emacs))))

(defun my-mac--editable-p ()
  (and (not buffer-read-only) (derived-mode-p 'text-mode 'prog-mode)))

;; Keep one owner, not a flag in each buffer: a buffer can also be on a tty.
(defvar my-mac--selection nil)
(defvar my-mac--selection-tick nil)

(defun my-mac--snapshot ()
  (list (selected-window) (current-buffer) (my-mac--state)
        (point) (mark t)))

(defun my-mac--remember-selection ()
  (setq my-mac--selection (my-mac--snapshot)
        my-mac--selection-tick (buffer-chars-modified-tick)))

(defun my-mac--check-selection ()
  ;; Check before evil-escape temporarily inserts and removes the first key.
  (when (and my-mac--selection
             (or (not (my-mac--temporary-p))
                 (eq this-command 'set-mark-command)))
    (setq my-mac--selection nil)))

(defun my-mac--temporary-p (&optional already-checked)
  (and my-mac--selection (use-region-p)
       (or already-checked (= my-mac--selection-tick (buffer-chars-modified-tick)))
       (equal my-mac--selection (my-mac--snapshot))))

(defvar my-mac--reverse-single nil
  "Remember the direction when Evil contracts a one-character range.")

(defun my-mac--post-command ()
  (unless (eq this-command 'my-mac-move) (setq my-mac--reverse-single nil))
  (cond
   ((and (eq this-command 'mouse-set-region)
         (eq (car-safe last-command-event) 'drag-mouse-1)
         (my-mac--context-p) (my-mac--editable-p)
         (eq (posn-window (event-start last-command-event)) (selected-window))
         (eq (posn-window (event-end last-command-event)) (selected-window)))
    ;; The mouse reports insertion boundaries, but Visual includes its end.
    (let ((start (posn-point (event-start last-command-event)))
          (end (posn-point (event-end last-command-event))))
      (when (and (integerp start) (integerp end) (/= start end))
        (my-mac--select start end))))
   ((and my-mac--selection (eq (nth 1 my-mac--selection) (current-buffer))
         (eq (nth 2 my-mac--selection) 'insert) (eq (my-mac--state) 'normal))
    (deactivate-mark)
    (setq my-mac--selection nil))
   (t (my-mac--check-selection))))

(defun my-mac--select (anchor end)
  (setq my-mac--reverse-single nil)
  (cond
   ((= anchor end)
    (when (eq (my-mac--state) 'visual) (evil-exit-visual-state))
    (deactivate-mark)
    (goto-char end))
   ((memq (my-mac--state) '(normal visual))
    (evil-visual-select (min anchor end) (max anchor end) 'inclusive
                        (if (< end anchor) -1 1))
    (when (= end (1- anchor)) (setq my-mac--reverse-single (my-mac--snapshot))))
   (t
    (goto-char end)
    (unless (and (region-active-p) (= (mark) anchor)) (push-mark anchor t t))
    (activate-mark)
    (setq deactivate-mark nil)
    (my-mac--remember-selection))))

(defun my-mac-select-all ()
  "Select accessible text without widening the buffer."
  (interactive)
  (my-mac--select (point-min) (point-max)))

(defun my-mac--vertical (n)
  (let ((last-command (if (eq last-command 'my-mac--vertical) 'next-line last-command))
        (line-move-visual t))
    (line-move n t)
    (setq this-command 'my-mac--vertical)))

(defun my-mac--move-to (dir mods)
  (let ((emacs (eq (my-mac--state) 'emacs))
        (n (if (memq dir '(left up)) -1 1)))
    (condition-case nil
        (cond
         ((memq 'super mods)
          (pcase dir
            ('left (if emacs (beginning-of-visual-line) (beginning-of-line)))
            ('right (if emacs (end-of-visual-line) (end-of-line)))
            ('up (goto-char (point-min)))
            ('down (goto-char (point-max)))))
         ((memq 'meta mods)
          (cond
           ((memq dir '(left right))
            (if emacs (forward-word n)
              (funcall (if (< n 0) #'evil-backward-word-begin #'evil-forward-word-begin)
                       1 (not (eq (my-mac--state) 'insert)))))
           (emacs (my-mac--vertical (* n (max 1 (- (window-body-height) next-screen-context-lines)))))
           ((< n 0) (evil-backward-paragraph 1))
           (t (evil-forward-paragraph 1))))
         ((memq dir '(left right)) (forward-char n))
         (t (my-mac--vertical n)))
      (beginning-of-buffer (goto-char (point-min)))
      (end-of-buffer (goto-char (point-max))))))

(defun my-mac-move ()
  "Move or extend from an insertion boundary, including in Visual state."
  (interactive)
  (let* ((mods (event-modifiers last-command-event))
         (dir (event-basic-type last-command-event))
         (visual (eq (my-mac--state) 'visual))
         (temporary (my-mac--temporary-p)))
    (cond
     ((memq 'shift mods)
      (let ((anchor (if temporary (mark) (point))))
        (when visual
          (let ((backwards (or (< (point) (mark))
                               (equal my-mac--reverse-single (my-mac--snapshot)))))
            (setq anchor (marker-position (if backwards evil-visual-end evil-visual-beginning)))
            (goto-char (if backwards evil-visual-beginning evil-visual-end))))
        (my-mac--move-to dir mods)
        (my-mac--select anchor (point))))
     ((and temporary (not mods) (memq dir '(left right)))
      (goto-char (if (eq dir 'left) (region-beginning) (region-end)))
      (deactivate-mark))
     (t
      (when temporary (deactivate-mark))
      (my-mac--move-to dir mods)
      (when (and (memq (my-mac--state) '(normal visual)) (eolp) (not (bolp)))
        (backward-char))))))

(defun my-mac-cancel-selection ()
  (interactive)
  (deactivate-mark))

(defun my-mac-delete-backward ()
  "Delete back to a word or line boundary, never joining lines."
  (interactive)
  (let ((end (point)) (limit (line-beginning-position)))
    (save-excursion
      (if (memq 'super (event-modifiers last-command-event))
          (if (eq (my-mac--state) 'emacs) (beginning-of-visual-line) (beginning-of-line))
        (if (eq (my-mac--state) 'emacs) (backward-word)
          (unless (bolp) (evil-backward-word-begin 1))))
      (my-mac-with-undo-step (delete-region (max limit (point)) end)))))

(defun my-mac--replace-selection (insert-text)
  (my-mac-with-undo-step
    (atomic-change-group
      (delete-region (region-beginning) (region-end))
      (deactivate-mark)
      (funcall insert-text))))

(defun my-mac--commit-text (original text)
  ;; Mac Port would queue each character of a committed phrase separately.
  (if (and (length> text 1) (my-mac--temporary-p)
           (my-mac--context-p) (my-mac--editable-p)
           (cl-every (lambda (ch) (eq (key-binding (vector ch)) 'self-insert-command)) text))
      (my-mac--replace-selection (lambda () (insert text)))
    (funcall original text)))

(defun my-mac--pre-command ()
  ;; evil-escape may have changed `this-command' from insertion to exit.
  (when (and (my-mac--temporary-p t) (my-mac--context-p) (my-mac--editable-p)
             (memq this-command '(self-insert-command newline newline-and-indent)))
    (let ((insert-command this-command))
      (setq this-command
            (lambda ()
              (interactive)
              (my-mac--replace-selection
               (lambda () (call-interactively insert-command))))))))

(defun my-mac-undo ()
  "Undo or, with Shift, redo without leaving Insert."
  (interactive)
  (when (eq (my-mac--state) 'visual) (evil-exit-visual-state))
  (deactivate-mark)
  (my-mac-with-undo-step
    (call-interactively (if (memq 'shift (event-modifiers last-command-event))
                            #'undo-fu-only-redo #'undo-fu-only-undo))))

(defun my-mac--binding (key command)
  (when (and (my-mac--context-p) (not (local-key-binding key)))
    (cond
     ((eq command 'my-mac-copy)
      (and (or (derived-mode-p 'text-mode 'prog-mode 'dired-mode 'help-mode 'grep-mode 'shell-mode)
               buffer-read-only) command))
     ((not (my-mac--editable-p)) nil)
     ((eq command 'delete)
      (cond ((or (eq (my-mac--state) 'visual) (my-mac--temporary-p)) #'my-mac-delete-selection)
            ((and (event-modifiers (aref key 0)) (memq (my-mac--state) '(insert emacs)))
             #'my-mac-delete-backward)))
     ((eq command 'temporary) (and (my-mac--temporary-p) #'my-mac-move))
     ((eq command 'cancel) (and (eq (my-mac--state) 'emacs) (my-mac--temporary-p)
                                #'my-mac-cancel-selection))
     ((and (eq command 'my-mac-move)
           (or (bound-and-true-p rectangle-mark-mode)
               (and (eq (my-mac--state) 'visual) (not (eq evil-visual-selection 'char))))) nil)
     (t command))))

(defvar my-mac--maps
  (let ((map (make-sparse-keymap)))
    (cl-labels ((bind (key command)
                  (define-key map key `(menu-item "" ,command :filter
                                                  ,(lambda (cmd) (my-mac--binding key cmd))))))
      (dolist (dir '(left right up down))
        (bind (vector dir) 'temporary)
        (dolist (mods '((shift) (super) (meta) (shift super) (shift meta)))
          (bind (vector (event-convert-list (append mods (list dir)))) #'my-mac-move)))
      (dolist (key '("<backspace>" "DEL" "<delete>" "<deletechar>"
                     "M-<backspace>" "M-DEL" "s-<backspace>" "s-DEL"))
        (bind (kbd key) 'delete))
      (bind [escape] 'cancel)
      (bind (kbd "s-a") #'my-mac-select-all)
      (bind (kbd "s-c") #'my-mac-copy)
      (bind (kbd "s-x") #'my-mac-cut)
      (bind (kbd "s-v") #'my-mac-paste)
      (bind (kbd "s-z") #'my-mac-undo)
      (bind (kbd "s-Z") #'my-mac-undo)
      ;; xremap adds Ctrl+Alt where COSMIC reserves the Super shortcut.
      (when (eq system-type 'gnu/linux)
        (bind (kbd "C-M-s-a") #'my-mac-select-all)
        (bind (kbd "C-M-s-x") #'my-mac-cut)
        (dolist (dir '(left right up down))
          (dolist (mods '((control meta super) (control meta shift super)))
            (bind (vector (event-convert-list (append mods (list dir)))) #'my-mac-move)))))
    `((my-mac-keys-mode . ,map))))

(with-eval-after-load 'evil
  (dolist (cmd '(my-mac-move my-mac-select-all my-mac-copy my-mac-cut my-mac-paste my-mac-delete-selection))
    (evil-set-command-property cmd :keep-visual t)))

(define-minor-mode my-mac-keys-mode
  "Use Mac editing shortcuts on graphical Mac Port and Linux frames."
  :global t :group 'editing
  (if my-mac-keys-mode
      (progn
        (add-to-list 'emulation-mode-map-alists 'my-mac--maps)
        (when (fboundp 'mac-unread-string)
          (advice-add 'mac-unread-string :around #'my-mac--commit-text))
        (add-hook 'pre-command-hook #'my-mac--check-selection -90)
        (add-hook 'pre-command-hook #'my-mac--pre-command 90)
        (add-hook 'post-command-hook #'my-mac--post-command 90))
    (setq emulation-mode-map-alists (delq 'my-mac--maps emulation-mode-map-alists)
          my-mac--selection nil my-mac--reverse-single nil)
    (advice-remove 'mac-unread-string #'my-mac--commit-text)
    (remove-hook 'pre-command-hook #'my-mac--check-selection)
    (remove-hook 'pre-command-hook #'my-mac--pre-command)
    (remove-hook 'post-command-hook #'my-mac--post-command)))

(provide 'init-macos)
;;; init-macos.el ends here
