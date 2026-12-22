;;; mac-keys-test.el --- Mac editing through the command loop -*- lexical-binding: t -*-

(require 'init-macos)

(defmacro my-mac-with-keys (state &rest body)
  (declare (indent 1))
  `(save-window-excursion
     (with-temp-buffer
       (switch-to-buffer (current-buffer))
       (text-mode)
       (insert "abc\nxyz")
       (goto-char 2)
       (buffer-enable-undo)
       (if ,state (evil-change-state ,state) (evil-local-mode -1))
       (let ((interprogram-cut-function nil) (interprogram-paste-function nil)
             (select-enable-clipboard nil) (select-enable-primary nil)
             (kill-ring nil) (kill-ring-yank-pointer nil)
             (was-enabled my-mac-keys-mode))
         (cl-letf (((symbol-function 'my-mac--frame-p) (lambda () t)))
           (unwind-protect
               (progn (my-mac-keys-mode 1) ,@body)
             (my-mac-keys-mode (if was-enabled 1 -1))))))))

(ert-deftest my-mac-cosmic-editing-keys ()
  (skip-unless (eq system-type 'gnu/linux))
  (my-mac-with-keys 'insert
    (let (clip)
      (cl-letf (((symbol-function 'gui-set-selection) (lambda (_ text) (setq clip text))))
        (execute-kbd-macro (kbd "C-M-s-<right> C-M-s-S-<left> C-M-s-x"))
        (should (equal clip "abc"))
        (should (equal (buffer-string) "\nxyz"))
        (execute-kbd-macro (kbd "C-M-s-a s-c"))
        (should (equal clip "\nxyz"))))))

(ert-deftest my-mac-shift-reverses-at-anchor ()
  (dolist (state '(normal insert emacs nil))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "S-<right> S-<left> S-<left> S-<right>"))
      (should (= (point) 2))
      (should-not (region-active-p))
      (execute-kbd-macro (kbd "S-<right> y"))
      (if (eq state 'normal)
          (progn (should (equal (car kill-ring) "b")) (should (evil-normal-state-p)))
        (should (equal (buffer-string) "ayc\nxyz"))
        (when state (should (eq evil-state state)))))))

(ert-deftest my-mac-drag-uses-insertion-boundaries ()
  (dolist (state '(normal insert emacs nil))
    (dolist (positions '((2 4) (4 2)))
      (my-mac-with-keys state
        (let ((start (list (selected-window) (car positions) '(10 . 0) 1))
              (end (list (selected-window) (cadr positions) '(30 . 0) 2)))
          (execute-kbd-macro (vector (list 'down-mouse-1 start)
                                     (list 'drag-mouse-1 start end) ?y)))
        (if (eq state 'normal)
            (should (equal (car kill-ring) "bc"))
          (should (equal (buffer-string) "ay\nxyz")))))))

(ert-deftest my-mac-vertical-move-follows-new-column ()
  (dolist (state '(normal insert emacs nil))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "S-<right> S-<down> y"))
      (if (eq state 'normal)
          (should (equal (car kill-ring) "bc\nxy"))
        (should (equal (buffer-string) "ayz"))))))

(ert-deftest my-mac-modified-backspace-stops-at-line-start ()
  (dolist (state '(insert emacs nil))
    (dolist (key '("M-<backspace>" "s-<backspace>"))
      (my-mac-with-keys state
        (goto-char 7)
        (execute-kbd-macro (kbd key) 2)
        (should (equal (buffer-string) "abc\nz"))
        (should-not kill-ring)))))

(ert-deftest my-mac-selection-does-not-follow-window-or-state ()
  (my-mac-with-keys 'emacs
    (execute-kbd-macro (kbd "S-<right>"))
    (select-window (split-window))
    (execute-kbd-macro "X")
    (should (equal (buffer-string) "abXc\nxyz")))
  (my-mac-with-keys 'insert
    (execute-kbd-macro (kbd "S-<right> C-z X"))
    (should (equal (buffer-string) "abXc\nxyz")))
  (my-mac-with-keys 'emacs
    (execute-kbd-macro (kbd "S-<right>"))
    (cl-letf (((symbol-function 'my-mac--frame-p) (lambda () nil)))
      (should-not (eq (key-binding [S-right]) 'my-mac-move))
      (execute-kbd-macro "X")
      (should (equal (buffer-string) "abXc\nxyz")))))

(ert-deftest my-mac-escape-before-replacement ()
  (my-mac-with-keys 'insert
    (execute-kbd-macro (kbd "S-<right> k j"))
    (should (evil-normal-state-p))
    (should-not (region-active-p))
    (should (equal (buffer-string) "abc\nxyz")))
  (my-mac-with-keys 'insert
    (execute-kbd-macro (kbd "S-<right> k x"))
    (should (equal (buffer-string) "akxc\nxyz"))))

(ert-deftest my-mac-committed-phrase-is-one-undo-step ()
  (dolist (state '(insert emacs nil))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "S-<right>"))
      (my-mac--commit-text #'ignore "")
      (should (equal (buffer-string) "abc\nxyz"))
      (my-mac--commit-text #'ignore "中文")
      (should (equal (buffer-string) "a中文c\nxyz"))
      (execute-kbd-macro (kbd "s-z"))
      (should (equal (buffer-string) "abc\nxyz")))))

(ert-deftest my-mac-replacement-is-one-undo-step ()
  (dolist (state '(insert emacs nil))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "S-<right> S-<right> X Y s-z"))
      (should (equal (buffer-string) "aX\nxyz"))
      (execute-kbd-macro (kbd "s-z"))
      (should (equal (buffer-string) "abc\nxyz"))
      (execute-kbd-macro (kbd "s-Z"))
      (should (equal (buffer-string) "aX\nxyz")))))

(ert-deftest my-mac-mark-and-selection-are-distinct ()
  (dolist (state '(insert emacs nil))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "C-SPC C-f X"))
      (should (equal (buffer-string) "abXc\nxyz")))
    (my-mac-with-keys state
      (execute-kbd-macro (kbd "S-<right> <left>"))
      (should (= (point) 2))
      (should-not (region-active-p))
      (execute-kbd-macro (kbd "s-a <backspace>"))
      (should (equal (buffer-string) ""))
      (should-not kill-ring))))

(ert-deftest my-mac-clipboard-through-visual-keys ()
  (my-mac-with-keys 'normal
    (let ((clip "X"))
      (cl-letf (((symbol-function 'gui-get-selection) (lambda (&rest _) clip))
                ((symbol-function 'gui-set-selection) (lambda (_ text) (setq clip text))))
        (execute-kbd-macro (kbd "s-v s-v s-z"))
        (should (equal (buffer-string) "aXbc\nxyz"))
        (goto-char 2)
        (execute-kbd-macro (kbd "C-v j l s-v"))
        (should (equal (buffer-string) "aXc\nxX"))
        (should (evil-normal-state-p))
        (execute-kbd-macro (kbd "s-a s-c"))
        (should (equal clip (buffer-string)))
        (should (evil-normal-state-p))))))

(ert-deftest my-mac-local-keys-and-switch-off ()
  (my-mac-with-keys 'normal
    (should (eq (key-binding [S-right]) 'my-mac-move))
    (execute-kbd-macro (kbd "C-z"))
    (should (evil-emacs-state-p))
    (should (eq (key-binding [S-right]) 'my-mac-move))
    (let ((overriding-terminal-local-map (make-sparse-keymap)))
      (should-not (eq (key-binding [S-right]) 'my-mac-move)))
    (org-mode)
    (should (eq (key-binding [S-right]) 'org-shiftright))
    (text-mode)
    (evil-insert-state)
    (my-mac-keys-mode -1)
    (should (eq (key-binding [S-right]) 'evil-forward-word-begin))))

;;; mac-keys-test.el ends here
