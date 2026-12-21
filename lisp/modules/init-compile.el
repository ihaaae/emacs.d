;;; init-compile.el --- Compile configuration  -*- lexical-binding: t -*-

;;; Code:

(add-hook 'prog-mode-hook
          (lambda () (add-hook 'after-save-hook #'my-save-run-function nil t)))

;; {{
(defvar my-save-run-timer nil "Internal timer.")

(defvar my-save-run-rules nil
  "Rules to execute shell command when saving.
In each rule, 1st item is default directory, 2nd item is the shell command.")

(defvar my-save-run-interval 4
  "The interval (seconds) to execute shell command.")

(defun my-save-run-function ()
  "Run shell command in `after-save-hook'."
  (interactive)
  (cond
   ((or (not my-save-run-timer)
        (> (- (float-time (current-time)) (float-time my-save-run-timer))
           my-save-run-interval))

    ;; start timer if not started yet
    (setq my-save-run-timer (current-time))

    ;; start updating
    (when buffer-file-name
      (dolist (rule my-save-run-rules)
        (let* ((default-directory (nth 0 rule))
               (cmd (nth 1 rule)))
          (when (file-in-directory-p buffer-file-name default-directory)
            (my-async-shell-command cmd))))))
   (t
    ;; do nothing, can't run ctags too often
    )))
;; }}

;; ANSI-escape coloring in compilation-mode
;; {{ http://stackoverflow.com/questions/13397737/ansi-coloring-in-compilation-mode
(ignore-errors
  (defun my-colorize-compilation-buffer ()
    (when (eq major-mode 'compilation-mode)
      (my-ensure 'ansi-color)
      (ansi-color-apply-on-region compilation-filter-start (point-max))))
  (add-hook 'compilation-filter-hook #'my-colorize-compilation-buffer))
;; }}

;; {{ compile setup
;; hide the compilation buffer automatically is not a good idea.
;; if compiling command is a unit test command
;; It's better let user decide when to hide something
(defvar my-do-bury-compilation-buffer nil
  "Hide compilation buffer if compile successfully.")

(defun my-compilation-finish-hide-buffer-on-success (buffer str)
  "Bury BUFFER whose name marches STR.
This function can be re-used by other major modes after compilation."
  (cond
   ;;there were errors
   ((string-match "exited abnormally" str)
    (message "There IS compilation errors, press C-x ` to visit!"))

   ;;no errors, make the compilation window go away in 0.5 seconds
   (t
    (when (and my-do-bury-compilation-buffer
               (buffer-name buffer)
               (string= "*compilation*" (buffer-name buffer)))
      ;; @see http://emacswiki.org/emacs/ModeCompile#toc2
      (bury-buffer "*compilation*")
      (winner-undo)
      (message "NO compilation error.")))))

(with-eval-after-load 'compile
  ;; @see http://xugx2007.blogspot.com.au/2007/06/benjamin-rutts-emacs-c-development-tips.html
  (setq compilation-finish-functions '(my-compilation-finish-hide-buffer-on-success)))
;; }}

(my-comma-leader-def
  "op" 'compile)

(provide 'init-compile)
;;; init-compile.el ends here
