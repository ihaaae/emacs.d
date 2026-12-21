;; emacs.d-test.el --- unit tests for redguardtoo/emacs.d -*- coding: utf-8; lexical-binding: t; -*-


;;; Commentary:
(require 'ert)
(require 'cl-lib)

(ert-deftest my-launcher-reflects-enabled-applications ()
  (dolist (entry '((init-gnus . "bb") (init-emms . "R")
                   (init-dictionary . "w") (init-pomodoro . "s1")))
    (let ((binding (lookup-key my-hydra-launcher/keymap (cdr entry))))
      (if (featurep (car entry))
          (should (commandp binding))
        (should-not (commandp binding)))))
  (should (commandp (lookup-key my-hydra-launcher/keymap "f"))))

(ert-deftest my-rss-requires-mail-and-browser ()
  (unless (and (featurep 'init-gnus) (featurep 'init-browser))
    (should-not (featurep 'init-rss)))
  (when (featurep 'init-gnus)
    (require 'gnus-art)
    (should (eq (featurep 'init-rss)
                (commandp (lookup-key my-hydra-gnus-article/keymap "d"))))))

(ert-deftest my-org-browser-binding-follows-browser-module ()
  (skip-unless (featurep 'init-org))
  (with-temp-buffer
    (org-mode)
    (evil-normal-state)
    (should (eq (featurep 'init-browser)
                (eq (key-binding (kbd "; g h")) 'my-browser-hacker-search)))))

(ert-deftest my-visual-search-uses-selected-filename ()
  (save-window-excursion
    (with-temp-buffer
      (switch-to-buffer (current-buffer))
      (text-mode)
      (evil-normal-state)
      (insert "open \"../lib/main.c\", now")
      (goto-char 10)
      (let (query)
        (cl-letf (((symbol-function 'consult-line)
                   (lambda (initial) (setq query initial))))
          (execute-kbd-macro "vif,ss"))
        (should (equal query (regexp-quote "main.c")))))))

(ert-deftest my-evil-change-inner-statement-keeps-assignment ()
  (save-window-excursion
    (with-temp-buffer
      (switch-to-buffer (current-buffer))
      (text-mode)
      (evil-normal-state)
      (insert "  total = price + tax;")
      (goto-char 6)
      (let ((kill-ring nil) (interprogram-cut-function nil))
        (execute-kbd-macro "civ"))
      (should (evil-insert-state-p))
      (should (equal (buffer-string) "  total = ;"))
      (should (eq (char-after) ?\;)))))

(ert-deftest my-js2-leader-keeps-local-prefix ()
  (with-temp-buffer
    (js2-mode)
    (evil-normal-state)
    (should (eq (key-binding (kbd "SPC n n")) 'js2-next-error))
    (should (eq (key-binding (kbd "SPC g")) 'my-hydra-git/body)))
  (with-temp-buffer
    (text-mode)
    (evil-normal-state)
    (should (commandp (key-binding (kbd "SPC n"))))))

(ert-deftest my-input-method-keeps-evil-escape-local ()
  (skip-unless (featurep 'init-chinese))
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
  (skip-unless (featurep 'init-spelling))
  (cl-letf (((symbol-value 'ispell-program-name) nil)
            ((symbol-function 'executable-find) (lambda (_program) nil)))
    (let ((error-data (should-error (my-spell-check-buffer) :type 'user-error)))
      (should (string-match-p "Install aspell or hunspell"
                              (error-message-string error-data))))))

(ert-deftest my-spell-check-buffer-runs-wucuo-in-normal-mode ()
  (skip-unless (featurep 'init-spelling))
  (let (checked-mode)
    (cl-letf (((symbol-value 'ispell-program-name) "aspell")
              ((symbol-function 'executable-find) (lambda (_program) "/fake/aspell"))
              ((symbol-function 'my-ensure) (lambda (_feature) t))
              ((symbol-function 'wucuo-spell-check-internal)
               (lambda () (setq checked-mode wucuo-flyspell-start-mode))))
      (my-spell-check-buffer)
      (should (equal checked-mode "normal")))))

(ert-run-tests-batch-and-exit)
