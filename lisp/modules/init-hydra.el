;;; init-hydra.el --- hydra (terminal context menu) setup -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

;; Build the menu after loading the modules, including when running compiled Lisp.
(eval
 `(defhydra my-hydra-launcher (:color blue)
    ("ss" wg-create-workgroup "Save workgroup" :column "Misc")
    ("ll" wg-open-workgroup "Load workgroup")
    ("B" my-bookmark-set "New bookmark")
    ("m" my-bookmark-goto "Goto bookmark")
    ,@(when (featurep 'init-gnus) '(("bb" dianyou-switch-gnus-buffer "Switch Gnus buffer")))
    ,@(when (featurep 'init-term-mode)
        '(("e" shellcop-erase-buffer "Erase buffer")
          ("r" shellcop-reset-with-new-command "Erase this buffer")
          ("z" shellcop-jump-around "Jump around (z.sh)")
          ("bh" my-insert-bash-history "Bash history")))
    ("f" my-recentf "Recent file")
    ,@(when (featurep 'init-dired) '(("d" my-recent-directory "Recent directory")))
    ("hh" my-random-favorite-color-theme "Favorite theme")
    ,@(when (featurep 'init-ibuffer) '(("ka" my-kill-all-but-current-buffer "Kill other buffers")))
    ,@(when (featurep 'init-org) '(("ca" org-capture "Call org-capture")))
    ("ii" imenu "Imenu")
    ("id" my-insert-date "Insert date string")
    ,@(when (featurep 'init-subtitles) '(("aa" my-srt-offset-subtitles-from-point "Adjust subtitle")))
    ,@(when (featurep 'init-programming) '(("tt" apheleia-format-buffer "Format code")))
    ("q" nil "Quit" :color red)
    ,@(when (featurep 'init-dictionary) my-dictionary-launcher-heads)
    ,@(when (featurep 'init-pomodoro) my-pomodoro-launcher-heads)
    ,@(when (featurep 'init-writing)
        '(("T" my-toggle-typewriter "Typewriter on/off")
          ("V" twm/toggle-sound-style "Old typewriter")))
    ("as" my-ascii-table "Ascii table")
    ,@(when (featurep 'init-emms) my-emms-launcher-heads)
    ("ac" aya-create "Create" :column "Auto Yasnippet")
    ("ae" my-aya-expand "Expand (C-])")
    ("ah" my-aya-expand-from-history "Expand from history")
    ("ad" aya-delete-from-history "Delete from history"))
 t)

(global-set-key (kbd "C-c C-y") 'my-hydra-launcher/body)

;; increase and decrease font size in GUI emacs
;; @see https://oremacs.com/download/london.pdf
(when (display-graphic-p)
  ;; Since we already use GUI Emacs, f2 is definitely available
  (defhydra my-hydra-zoom (global-map "<f2>")
    "Zoom"
    ("g" text-scale-increase "in")
    ("l" text-scale-decrease "out")
    ("r" (text-scale-set 0) "reset")
    ("q" nil "quit")))

;; {{ @see https://github.com/abo-abo/hydra/blob/master/hydra-examples.el
(defvar whitespace-mode nil)
(defhydra my-hydra-toggle (:color pink)
  "
_u_ company-ispell     %(and (boundp 'company-backends) (memq 'company-ispell company-backends) t)
_a_ abbrev-mode:       %`abbrev-mode
_d_ debug-on-error:    %`debug-on-error
_f_ auto-fill-mode:    %`auto-fill-function
_t_ truncate-lines:    %`truncate-lines
_w_ whitespace-mode:   %`whitespace-mode
_i_ indent-tabs-mode:   %`indent-tabs-mode
"
  ("u" toggle-company-ispell nil)
  ("a" abbrev-mode nil)
  ("d" toggle-debug-on-error nil)
  ("f" auto-fill-mode nil)
  ("t" toggle-truncate-lines nil)
  ("w" whitespace-mode nil)
  ("i" (lambda () (interactive) (setq indent-tabs-mode (not indent-tabs-mode))) nil)
  ("q" nil "quit"))
;; Recommended binding:
(global-set-key (kbd "C-c C-t") 'my-hydra-toggle/body)
;; }}

(provide 'init-hydra)
;;; init-hydra.el ends here
