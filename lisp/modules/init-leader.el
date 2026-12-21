;;; init-leader.el --- Shared leader bindings  -*- lexical-binding: t -*-

;;; Commentary:

;; Within each leader, group keys by how to remember them.  Familiar
;; sequences take precedence over repeated letters, then mnemonics.
;; For example, cc follows Evil Nerd Commenter, rr repeats r for recent
;; files, and rp abbreviates relative path.  A letter can have several
;; meanings: compare c for comments with c for Org's C-c prefix.

;;; Code:

;;; Comma: familiar key sequences

(my-comma-leader-def
  ;; Drop Control from C-x sequences.  Keep b for buffer switching
  ;; and o for window selection, using Consult and Ace Window.
  "x0" 'delete-window
  "x1" 'delete-other-windows
  "x2" 'split-window-vertically
  "x3" 'split-window-horizontally
  "xb" 'consult-buffer
  "xf" 'find-file
  "xg" 'magit-status
  "xh" 'mark-whole-buffer
  "xk" 'kill-buffer
  "xo" 'ace-window
  "xs" 'save-buffer

  ;; Shorten C-x v v and C-x v g in two different ways.
  "xv" 'vc-next-action
  "vg" 'vc-annotate

  ;; Local extensions to x.  Both x/ and k/ follow C-x 4 f in purpose.
  "x/" 'find-file-other-window
  "k/" 'find-file-other-window
  "xd" 'magit-file-dispatch
  "xp" 'magit-dispatch
  "xm" 'execute-extended-command ; M-x
  "xx" 'er/expand-region
  "xz" 'my-switch-to-shell

  ;; Org's C-c sequences.  The angle brackets also work on a region.
  "c$" 'org-archive-subtree
  "c<" 'org-do-promote
  "c>" 'org-do-demote
  "cxi" 'org-clock-in
  "cxo" 'org-clock-out
  "cxr" 'org-clock-report ; r for report, unlike current Org's C-c C-x C-r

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

  ;; Winum: select a window by number.
  "0" 'winum-select-window-0-or-10
  "1" 'winum-select-window-1
  "2" 'winum-select-window-2
  "3" 'winum-select-window-3
  "4" 'winum-select-window-4
  "5" 'winum-select-window-5
  "6" 'winum-select-window-6
  "7" 'winum-select-window-7
  "8" 'winum-select-window-8
  "9" 'winum-select-window-9

  ;; Keyfreq showed frequent window changes.  s0..s3 mirror x0..x3.
  "s0" 'delete-window
  "s1" 'delete-other-windows
  "s2" 'split-window-vertically
  "s3" 'split-window-horizontally
  "oo" 'delete-other-windows

  ;; Auto Yasnippet: same keys as `my-hydra-launcher'.
  "ac" 'aya-create
  "ae" 'my-aya-expand
  "ah" 'my-aya-expand-from-history
  "ad" 'aya-delete-from-history

  ;;; Comma: single keys and repeated letters

  "/" 'my-toggle-input-method
  "aa" 'copy-to-x-clipboard
  "pp" 'paste-from-x-clipboard
  "yy" 'my-browse-kill-ring

  "bb" 'my-switch-to-previous-buffer
  "ff" 'my-toggle-full-window ; like Win+F in i3
  "uu" 'my-transient-winner-undo
  "ww" 'my-narrow-or-widen-dwim
  "hh" 'hs-toggle-hiding

  "rr" 'my-recentf
  "tt" 'find-file-in-current-directory
  "jj" 'find-file-in-project-at-point
  "kk" 'find-file-in-project-by-selected
  "ii" 'consult-imenu
  "vv" 'evil-goto-definition
  "ee" 'eval-expression

  ;; Search the buffer, directory, project or Git repository.
  "ss" '(lambda () (interactive) (consult-line (my-selected-str t)))
  "dd" 'fastctags-grep-current-directory
  "qq" 'fastctags-grep
  "gg" 'my-git-grep

  ;;; Comma: mnemonics and related commands

  ;; Buffer / kill works in either order.
  "bk" 'kill-buffer-and-window
  "kb" 'kill-buffer-and-window

  ;; Ace Window, window layouts and frame toggles.
  "aw" 'ace-swap-window
  "af" 'ace-maximize-window
  "fw" 'my-single-window-and-toggle-follow-mode
  "cr" 'my-windows-setup
  "tff" 'toggle-frame-fullscreen
  "tfm" 'toggle-frame-maximized

  ;; File and directory lookup, then file names and paths.
  "dj" 'dired-jump
  "ip" 'find-file-in-project
  "kn" 'find-file-with-similar-name ; ffip v5.3.1
  "kd" 'find-directory-in-project-by-selected
  "fn" 'cp-filename-of-current-buffer
  "fc" 'cp-filename-and-content-of-current-buffer
  "fp" 'cp-fullpath-of-current-buffer
  "rp" 'cp-root-relative-path-of-current-buffer

  ;; Beginning / end of defun, string beginning / end, and up a list.
  "bf" 'beginning-of-defun
  "ef" 'end-of-defun
  "sb" 'my-current-string-beginning
  "se" 'my-current-string-end
  "bu" 'backward-up-list

  ;; Functions, tags and Imenu.
  "hf" 'find-function
  "wf" 'popup-which-function
  "ft" 'fastctags-nav-find-tag
  "rt" 'fastctags-nav-recent-tag
  "ic" 'my-imenu-comments

  ;; Search history, Pinyin search and structural search / rewrite.
  "sh" 'my-select-from-search-text-history
  "dc" 'my-grep-pinyin-in-current-directory
  "dg" 'my-grep-pinyin-in-project
  "as" 'ast-grep-search
  "ag" 'ast-grep-rewrite
  "rv" 'my-rename-thing-at-point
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
  "vr" 'vertico-repeat

  ;; Alignment, cleanup and Flyspell.
  "ar" 'align-regexp
  "tr" 'my-cleanup-buffer-safe
  "fb" 'my-spell-check-buffer
  "fe" 'flyspell-goto-next-error
  "fa" 'flyspell-auto-correct-word

  ;; Git and version control (see also xg, xd, xp, xv, vg and gg).
  "gf" 'my-git-find-file
  "gd" 'ffip-show-diff-by-description ; find-file-in-project 5.3.0+
  "vf" 'my-vc-rename-file-and-buffer
  "vc" 'my-vc-copy-file-and-rename-buffer
  "va" 'git-add-current-file
  "vk" 'git-checkout-current-file
  "vm" 'vc-msg-show
  "v=" 'git-gutter:popup-hunk
  "ih" 'my-git-goto-gutter
  ;; p: previous; n: next; w: hash; W: complete hash; g: nth version; q: quit
  "tm" 'my-git-timemachine

  ;; Org commands outside the C-c family.
  "og" 'org-agenda
  "otl" 'org-toggle-link-display

  ;; Evaluate, compile and run by language.
  "eb" 'eval-buffer
  "op" 'compile
  "runjs" 'run-js
  "runpy" 'run-python
  "jsr" 'js-comint-send-region
  "jsb" 'my-js-clear-send-buffer
  "nm" 'js2hl-add-namespace-to-thing-at-point
  "jp" 'my-print-json-path

  ;; Shell buffers and web server restarts.
  "em" 'shellcop-erase-buffer
  "sf" 'shellcop-search-in-shell-buffer-of-other-window
  "wrn" 'httpd-restart-now
  "wrd" 'httpd-restart-at-default-directory)

;;; Space: familiar sequences, paired keys and mnemonics

(my-space-leader-def
  "xc" 'save-buffers-kill-terminal ; C-x C-c

  ;; Next / previous.  See also the SPC n/p bindings in init-ediff.el.
  "n" (lambda ()
        (interactive)
        (if (derived-mode-p 'diff-mode) (my-search-next-diff-hunk)
          (my-search-next-merge-conflict)))
  "p" (lambda ()
        (interactive)
        (if (derived-mode-p 'diff-mode) (my-search-prev-diff-hunk)
          (my-search-prev-merge-conflict)))

  ;; Repeat Evil's j/k directions to scroll the other window.
  "jj" 'scroll-other-window
  "kk" 'scroll-other-window-up

  ;; Save / load a layout and pick a favorite theme, as in `my-hydra-launcher'.
  "ss" 'wg-create-workgroup
  "ll" 'wg-open-workgroup
  "hh" 'my-random-favorite-color-theme
  "lt" 'my-load-theme

  "dd" 'pwd
  "ii" 'my-toggle-indentation
  "yy" 'my-hydra-zoom/body
  "g" 'my-hydra-git/body
  "mf" 'mark-defun
  "sc" 'shell-command)

;;; Semicolon: jump to text or look it up

(my-semicolon-leader-def
  ;; Single keys for visible targets.
  ";" 'ace-pinyin-jump-char-2
  "w" 'mybigword-big-words-in-current-window
  "s" 'avy-goto-word-or-subword-1
  "a" 'avy-goto-char-timer

  ;; Dictionaries, man pages and web search.
  "db" 'my-dict-complete-definition ; details
  "dt" 'my-dict-simple-definition ; summary
  "dd" 'my-lookup-dict-org
  "mm" 'my-lookup-doc-in-man
  "gh" 'my-browser-hacker-search)

(provide 'init-leader)
;;; init-leader.el ends here
