;;; init-leader.el --- Shared leader bindings  -*- lexical-binding: t -*-

;;; Commentary:

;; Within each leader, group keys by how to remember them.  Familiar
;; sequences take precedence over repeated letters, then mnemonics.
;; For example, cc follows Evil Nerd Commenter, rr repeats r for recent
;; files, and rp abbreviates relative path.  A letter can have several
;; meanings: compare c for comments with c for Org's C-c prefix.

;;; Code:

;; Leader keys in Normal and Visual states
(general-create-definer my-comma-leader-def
  :prefix ","
  :states '(normal visual))

(general-create-definer my-space-leader-def
  :prefix "SPC"
  :states '(normal visual))

(general-create-definer my-semicolon-leader-def
  :prefix ";"
  :states '(normal visual))

(require-package 'hydra)
(require 'hydra)

(require-package 'which-key)

;;; Comma: familiar key sequences

(my-comma-leader-def
  ;; Drop Control from C-x sequences.  Keep b for buffer switching
  ;; and o for window selection, using Consult and Ace Window.
  "x0" 'delete-window
  "x1" 'delete-other-windows
  "x2" 'split-window-vertically
  "x3" 'split-window-horizontally
  "xf" 'find-file
  "xh" 'mark-whole-buffer
  "xk" 'kill-buffer
  "xs" 'save-buffer

  ;; Local extensions to x.  Both x/ and k/ follow C-x 4 f in purpose.
  "x/" 'find-file-other-window
  "k/" 'find-file-other-window
  "xm" 'execute-extended-command ; M-x
  "xx" 'er/expand-region

  ;; Evil Nerd Commenter's defaults, plus a paragraph wrapper and HTML tags.
  "," 'evilnc-comment-operator
  "ci" 'evilnc-comment-or-uncomment-lines
  "cl" 'evilnc-quick-comment-or-uncomment-to-the-line
  "cc" 'evilnc-copy-and-comment-lines
  "cp" 'my-evilnc-comment-or-uncomment-paragraphs
  "ct" 'evilnc-comment-or-uncomment-html-tag ; evil-nerd-commenter v3.3.0 required

  ;; Evil's mark command and C-w h/j/k/l directions.
  "m" 'evil-set-marker
  "wh" 'evil-window-left
  "wj" 'evil-window-down
  "wk" 'evil-window-up
  "wl" 'evil-window-right

  ;; Keyfreq showed frequent window changes.  s0..s3 mirror x0..x3.
  "s0" 'delete-window
  "s1" 'delete-other-windows
  "s2" 'split-window-vertically
  "s3" 'split-window-horizontally
  "oo" 'delete-other-windows

  ;;; Comma: single keys and repeated letters

  "aa" 'copy-to-x-clipboard
  "pp" 'paste-from-x-clipboard
  "yy" 'my-browse-kill-ring

  "bb" 'my-switch-to-previous-buffer
  "hh" 'hs-toggle-hiding

  "vv" 'evil-goto-definition
  "ee" 'eval-expression

  ;;; Comma: mnemonics and related commands

  ;; Buffer / kill works in either order.
  "bk" 'kill-buffer-and-window
  "kb" 'kill-buffer-and-window

  ;; File and directory lookup, then file names and paths.
  "fn" 'cp-filename-of-current-buffer
  "fc" 'cp-filename-and-content-of-current-buffer
  "fp" 'cp-fullpath-of-current-buffer
  "rp" 'cp-root-relative-path-of-current-buffer

  ;; Beginning / end of defun, string beginning / end, and up a list.
  "bf" 'beginning-of-defun
  "ef" 'end-of-defun
  "bu" 'backward-up-list

  ;; Functions, tags and Imenu.
  "hf" 'find-function
  "ic" 'my-imenu-comments

  "rb" 'evilmr-replace-in-buffer

  ;; Select / delete items and compare selections A and B.
  "si" 'evilmi-select-items
  "di" 'evilmi-delete-items
  "da" 'diff-lisp-mark-selected-text-as-a
  "db" 'diff-lisp-diff-a-and-b

  ;; Kill ring and clipboard history.
  "kc" 'my-kill-ring-to-clipboard
  "yp" 'cliphist-paste-item
  "yu" 'cliphist-select-item

  ;; Undo, resume and repeat.
  "su" 'vundo
  "fr" 'cmd-rewind-resume

  "ar" 'align-regexp
  "eb" 'eval-buffer)

;;; Space: familiar sequences, paired keys and mnemonics

(my-space-leader-def
  "xc" 'save-buffers-kill-terminal ; C-x C-c

  "hh" 'my-random-favorite-color-theme
  "lt" 'my-load-theme

  "dd" 'pwd
  "yy" 'my-hydra-zoom/body
  "mf" 'mark-defun
  "sc" 'shell-command)

;;; Semicolon: jump to text or look it up

(my-semicolon-leader-def
  ;; Single keys for visible targets.
  ";" 'ace-pinyin-jump-char-2
  "s" 'avy-goto-word-or-subword-1
  "a" 'avy-goto-char-timer)

;; {{ which-key-mode
(defvar my-show-which-key-when-press-C-h nil)
(with-eval-after-load 'which-key
  (setq which-key-allow-imprecise-window-fit t) ; performance
  (setq which-key-separator ":")
  (setq which-key-idle-delay 1.5)
  (when my-show-which-key-when-press-C-h
    ;; @see https://twitter.com/bartuka_/status/1327375348959498240?s=20
    ;; Therefore, the which-key pane only appears if I hit C-h explicitly.
    ;; C-c <C-h> for example - by Wanderson Ferreira
    (setq which-key-idle-delay 10000)
    (setq which-key-show-early-on-C-h t))
  (setq which-key-idle-secondary-delay 0.05))
(my-run-with-idle-timer 2 #'which-key-mode)
;; }}

(provide 'init-leader)
;;; init-leader.el ends here
