;;; meow-input-test.el --- Isolated Meow input tests  -*- lexical-binding: t -*-

;; Run after init.el so the shared leader keys are available.
(require 'ert)
(defvar my-macos-p nil)
(defvar liberime-load-on-require)
(require 'init-chinese)
(require 'meow)

(defmacro my-with-meow-input-buffer (&rest body)
  "Run BODY with a selected editing buffer and no native dependencies."
  (declare (indent 0))
  `(let ((default-input-method "latin-1-prefix")
         (input-method-history nil))
     (save-window-excursion
       (with-temp-buffer
         (switch-to-buffer (current-buffer))
         (text-mode)
         (meow-mode 1)
         ,@body))))

(ert-deftest my-meow-lightweight-escape ()
  ;; The full test process has already loaded init-chinese.
  (with-temp-buffer
    (let ((status
           (call-process
            (expand-file-name invocation-name invocation-directory) nil t nil
            "-Q" "--batch" "--eval" "(setq startup-now t)"
            "-l" user-init-file "--eval"
            (prin1-to-string
             '(progn
                (text-mode)
                (execute-kbd-macro "ikj")
                (unless (and my-lightweight-mode-p (featurep 'init-ediff)
                             (meow-normal-mode-p) (zerop (buffer-size)))
                  (error "Lightweight kj left state %s and text %S"
                         meow--current-state (buffer-string))))))))
      (ert-info ((buffer-string)) (should (zerop status))))))

(ert-deftest my-meow-input-restore ()
  (my-with-meow-input-buffer
    (execute-kbd-macro (kbd "C-\\"))
    (should (meow-insert-mode-p))
    (should (equal current-input-method default-input-method))
    (execute-kbd-macro [escape])
    (should (meow-normal-mode-p))
    (should-not current-input-method)
    (my-with-meow-input-buffer
      (meow-insert)
      (should-not current-input-method))
    (execute-kbd-macro ",/")
    (should (meow-insert-mode-p))
    (should (equal current-input-method default-input-method))
    (meow--switch-state 'keypad)
    (should-not current-input-method)
    (meow--switch-state 'insert)
    (should (equal current-input-method default-input-method))
    (meow-insert-exit)
    (meow-insert)
    (should (equal current-input-method default-input-method))
    (should (eq (key-binding "k") 'self-insert-command))
    (execute-kbd-macro "kj,/")
    (should (equal (buffer-string) "kj"))
    (should-not current-input-method)
    (meow-insert-exit)
    (meow-insert)
    (should-not current-input-method)))

(ert-deftest my-meow-input-native ()
  (my-with-meow-input-buffer
    (meow-mode -1)
    (my-toggle-input-method)
    (should current-input-method)
    (should-not (meow-insert-mode-p))
    (should (eq (key-binding ",") 'self-insert-command))
    (meow-mode 1)
    (should-not current-input-method)
    (meow-insert)
    (should current-input-method)
    (meow-mode -1)
    (should current-input-method)))

(ert-deftest my-meow-input-pairs ()
  (my-with-meow-input-buffer
    (meow-insert)
    (execute-kbd-macro "kxk,akkj")
    (should (equal (buffer-string) "kxk,ak"))
    (should (meow-normal-mode-p))
    (meow-insert)
    (cl-letf (((symbol-function 'read-event)
               (lambda (_prompt _inherit timeout) (should (= timeout 0.3)) nil)))
      (execute-kbd-macro "k"))
    (execute-kbd-macro "j")
    (should (equal (buffer-string) "kxk,akkj"))
    (should (meow-insert-mode-p))))

(ert-deftest my-meow-input-rimel-composition ()
  (let ((liberime-load-on-require nil)) (require 'rimel))
  (my-with-meow-input-buffer
    (meow-insert)
    (should (equal (rimel-input-method ?,) '(?,)))
    (dolist (event '(27 escape))
      (let ((pending "k") (unread-command-events (list event)))
        (cl-letf (((symbol-function 'liberime-get-input) (lambda () pending))
                  ((symbol-function 'liberime-process-keys)
                   (lambda (keys) (should (equal keys [escape])) (setq pending "")))
                  ((symbol-function 'rimel--update-display) #'ignore)
                  ((symbol-function 'rimel--get-commit) #'ignore))
          (should-not (rimel--composition-loop))
          (should (equal pending ""))
          (should (meow-insert-mode-p)))))))

;;; meow-input-test.el ends here
