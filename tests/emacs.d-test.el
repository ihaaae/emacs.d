;; emacs.d-test.el --- unit tests for redguardtoo/emacs.d -*- coding: utf-8; lexical-binding: t; -*-


;;; Commentary:
(require 'ert)
(require 'cl-lib)

(add-to-list 'load-path
             (expand-file-name "../lisp" (file-name-directory load-file-name)))
(require 'init-spelling)

(when (featurep 'meow)
  (add-to-list 'load-path (file-name-directory load-file-name))
  (load "meow-pinyin-test")
  (load "meow-objects-test")
  (load "meow-input-test")
  (load "meow-leaders-test")

  (ert-deftest my-meow-keypad-returns-to-normal ()
    (save-window-excursion
      (with-temp-buffer
        (switch-to-buffer (current-buffer))
        (text-mode)
        (delete-other-windows)
        (execute-kbd-macro "\\x2")
        (should (= 2 (length (window-list))))
        (should (meow-normal-mode-p))
        (should (eq (key-binding " g") 'my-hydra-git/body)))))

  (ert-deftest my-meow-native-and-local-keys ()
    (with-temp-buffer
      (org-mode)
      (should (eq (key-binding ";g") 'my-open-pdf-goto-page))
      (should (eq (key-binding ";Gh") 'my-browser-hacker-search))
      (should (eq (key-binding ",rr") 'my-recentf))
      (text-mode)
      (should (eq (key-binding ";gh") 'my-browser-hacker-search))
      (my-meow-toggle-native)
      (should (eq (key-binding "k") 'self-insert-command))
      (should (eq (key-binding (kbd "C-z")) 'my-meow-toggle-native))
      (my-meow-toggle-native)
      (should (eq (key-binding "k") 'meow-prev))
      (help-mode)
      (should (meow-motion-mode-p))
      (should-not (eq (key-binding (kbd "C-z")) 'my-meow-toggle-native))
      (should-not (eq (key-binding " ") 'meow-keypad)))))

(ert-deftest my-visual-search-uses-selected-filename ()
  (save-window-excursion
    (with-temp-buffer
      (switch-to-buffer (current-buffer))
      (text-mode)
      (insert "open \"../lib/main.c\", now")
      (goto-char 10)
      (let (query)
        (cl-letf (((symbol-function 'consult-line)
                   (lambda (initial) (setq query initial))))
          (execute-kbd-macro (if my-use-evil "vif,ss" "/f,ss")))
        (should (equal query (regexp-quote "main.c")))))))

(ert-deftest my-change-inner-statement-keeps-assignment ()
  (save-window-excursion
    (with-temp-buffer
      (switch-to-buffer (current-buffer))
      (text-mode)
      (insert "  total = price + tax;")
      (goto-char 6)
      (let ((kill-ring nil) (interprogram-cut-function nil))
        (execute-kbd-macro (if my-use-evil "civ" "/Vc")))
      (should (if my-use-evil (evil-insert-state-p) (meow-insert-mode-p)))
      (should (equal (buffer-string) "  total = ;"))
      (should (eq (char-after) ?\;)))))

(ert-deftest my-js2-leader-keeps-local-prefix ()
  (with-temp-buffer
    (js2-mode)
    (should (eq (key-binding (kbd "SPC n n")) 'js2-next-error))
    (should (eq (key-binding (kbd "SPC g")) 'my-hydra-git/body)))
  (with-temp-buffer
    (text-mode)
    (should (commandp (key-binding (kbd "SPC n"))))))

(ert-deftest my-input-method-keeps-evil-escape-local ()
  (skip-unless my-use-evil)
  ;; Exercise Evil's restore path without needing a native module on CI.
  (let ((default-input-method "latin-1-prefix")
        (input-method-history nil))
    (with-temp-buffer
      (text-mode)
      (evil-normal-state)
      (my-toggle-input-method)
      (should (evil-insert-state-p))
      (should (equal current-input-method default-input-method))
      (should (run-hook-with-args-until-success 'evil-escape-inhibit-functions))
      (with-temp-buffer
        (should evil-escape-mode)
        (should-not (run-hook-with-args-until-success 'evil-escape-inhibit-functions)))
      (evil-normal-state)
      (my-toggle-input-method)
      (should (equal current-input-method default-input-method))
      (my-toggle-input-method)
      (should-not current-input-method))))

(ert-deftest my-spell-check-buffer-reports-missing-backend ()
  (cl-letf (((symbol-value 'ispell-program-name) nil)
            ((symbol-function 'executable-find) (lambda (_program) nil)))
    (let ((error-data (should-error (my-spell-check-buffer) :type 'user-error)))
      (should (string-match-p "Install aspell or hunspell"
                              (error-message-string error-data))))))

(ert-deftest my-spell-check-buffer-runs-wucuo-in-normal-mode ()
  (let (checked-mode)
    (cl-letf (((symbol-value 'ispell-program-name) "aspell")
              ((symbol-function 'executable-find) (lambda (_program) "/fake/aspell"))
              ((symbol-function 'my-ensure) (lambda (_feature) t))
              ((symbol-function 'wucuo-spell-check-internal)
               (lambda () (setq checked-mode wucuo-flyspell-start-mode))))
      (my-spell-check-buffer)
      (should (equal checked-mode "normal")))))

(ert-run-tests-batch-and-exit)
