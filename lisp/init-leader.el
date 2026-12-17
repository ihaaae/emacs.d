;;; init-leader.el --- Shared leader bindings  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(my-comma-leader-def
  "," 'evilnc-comment-operator
  "/" 'my-toggle-input-method
  "bf" 'beginning-of-defun
  "bu" 'backward-up-list
  "ef" 'end-of-defun
  "m" 'evil-set-marker
  "em" 'shellcop-erase-buffer
  "eb" 'eval-buffer
  "ee" 'eval-expression
  "aa" 'copy-to-x-clipboard ; used frequently
  "aw" 'ace-swap-window
  "af" 'ace-delete-other-windows
  "ac" 'aya-create
  "ae" 'my-aya-expand
  "ah" 'my-aya-expand-from-history
  "ad" 'aya-delete-from-history
  "pp" 'paste-from-x-clipboard ; used frequently
  "xg" 'magit-status
  "xp" 'magit-dispatch
  "xd" 'magit-file-dispatch
  "sb" 'my-current-string-beginning
  "se" 'my-current-string-end
  "su" 'vundo
  "kc" 'my-kill-ring-to-clipboard
  "fn" 'cp-filename-of-current-buffer
  "fc" 'cp-filename-and-content-of-current-buffer
  "fp" 'cp-fullpath-of-current-buffer
  "fw" 'my-single-window-and-toggle-follow-mode
  "rp" 'cp-root-relative-path-of-current-buffer
  "dj" 'dired-jump ;; open the dired from current file
  "xo" 'ace-window
  "ff" 'my-toggle-full-window ;; I use WIN+F in i3
  "ip" 'find-file-in-project
  "tt" 'find-file-in-current-directory
  "jj" 'find-file-in-project-at-point
  "kk" 'find-file-in-project-by-selected
  "kn" 'find-file-with-similar-name ; ffip v5.3.1
  "kd" 'find-directory-in-project-by-selected
  "k/" 'find-file-other-window
  "hf" 'find-function
  "hh" 'hs-toggle-hiding ; hide&show code block
  "tr" 'my-cleanup-buffer-safe
  "tff" 'toggle-frame-fullscreen
  "tfm" 'toggle-frame-maximized
  "ci" 'evilnc-comment-or-uncomment-lines
  "cl" 'evilnc-quick-comment-or-uncomment-to-the-line
  "cc" 'evilnc-copy-and-comment-lines
  "cp" 'my-evilnc-comment-or-uncomment-paragraphs
  "ct" 'evilnc-comment-or-uncomment-html-tag ; evil-nerd-commenter v3.3.0 required
  "ic" 'my-imenu-comments
  ;; {{ window move
  "wh" 'evil-window-left
  "wl" 'evil-window-right
  "wk" 'evil-window-up
  "wj" 'evil-window-down
  ;; }}
  "rv" 'my-rename-thing-at-point
  "ag" 'ast-grep-rewrite
  "as" 'ast-grep-search
  "nm" 'js2hl-add-namespace-to-thing-at-point
  "rb" 'evilmr-replace-in-buffer
  "rt" 'fastctags-nav-recent-tag
  "ft" 'fastctags-nav-find-tag
  "yy" 'my-browse-kill-ring
  "gf" 'my-git-find-file ; find file
  "gg" 'my-git-grep ; quickest grep should be easy to press
  "gd" 'ffip-show-diff-by-description ;find-file-in-project 5.3.0+
  "vv" 'evil-goto-definition ; frequently used
  "sh" 'my-select-from-search-text-history
  "runjs" 'run-js
  "runpy" 'run-python
  "jsr" 'js-comint-send-region
  "jsb" 'my-js-clear-send-buffer
  "bb" 'my-switch-to-previous-buffer
  "kb" 'kill-buffer-and-window
  "bk" 'kill-buffer-and-window
  "ii" 'consult-imenu
  ;; @see https://github.com/pidu/git-timemachine
  ;; p: previous; n: next; w:hash; W:complete hash; g:nth version; q:quit
  "tm" 'my-git-timemachine
  ;; toggle overview,  @see http://emacs.wordpress.com/2007/01/16/quick-and-dirty-code-folding/
  "op" 'compile
  "c$" 'org-archive-subtree ; `C-c $'
  ;; org-do-demote/org-do-premote support selected region
  "c<" 'org-do-promote ; `C-c C-<'
  "c>" 'org-do-demote ; `C-c C->'
  "cxi" 'org-clock-in ; `C-c C-x C-i'
  "cxo" 'org-clock-out ; `C-c C-x C-o'
  "cxr" 'org-clock-report ; `C-c C-x C-r'
  "qq" 'fastctags-grep
  "dd" 'fastctags-grep-current-directory
  "dc" 'my-grep-pinyin-in-current-directory
  "dg" 'my-grep-pinyin-in-project
  "rr" 'my-recentf
  "da" 'diff-lisp-mark-selected-text-as-a
  "db" 'diff-lisp-diff-a-and-b
  "di" 'evilmi-delete-items
  "si" 'evilmi-select-items
  "jp" 'my-print-json-path
  ;; {{ @see http://ergoemacs.org/emacs/emacs_pinky_2020.html
  ;; `keyfreq-show' proved sub-window operations happen most.
  "x0" 'delete-window
  "x1" 'delete-other-windows
  "x2" 'split-window-vertically
  "x3" 'split-window-horizontally
  "s0" 'delete-window
  "s1" 'delete-other-windows
  "s2" 'split-window-vertically
  "s3" 'split-window-horizontally
  "oo" 'delete-other-windows
  ;; }}
  "cr" 'my-windows-setup
  "uu" 'my-transient-winner-undo
  "fr" 'cmd-rewind-resume
  "vr" 'vertico-repeat
  "ss" '(lambda () (interactive) (consult-line (my-selected-str t)))
  "sf" 'shellcop-search-in-shell-buffer-of-other-window
  "fb" 'my-spell-check-buffer
  "fe" 'flyspell-goto-next-error
  "fa" 'flyspell-auto-correct-word
  "og" 'org-agenda

  "otl" 'org-toggle-link-display
  "ar" 'align-regexp
  "wrn" 'httpd-restart-now
  "wrd" 'httpd-restart-at-default-directory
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
  "xm" 'execute-extended-command
  "xx" 'er/expand-region
  "xb" 'consult-buffer
  "xf" 'find-file
  "x/" 'find-file-other-window
  "xh" 'mark-whole-buffer
  "xk" 'kill-buffer
  "xs" 'save-buffer
  "xz" 'my-switch-to-shell
  "vf" 'my-vc-rename-file-and-buffer
  "vc" 'my-vc-copy-file-and-rename-buffer
  "xv" 'vc-next-action ; 'C-x v v' in original
  "va" 'git-add-current-file
  "vk" 'git-checkout-current-file
  "vg" 'vc-annotate ; 'C-x v g' in original
  "vm" 'vc-msg-show
  "v=" 'git-gutter:popup-hunk
  "yp" 'cliphist-paste-item
  "yu" 'cliphist-select-item
  "ih" 'my-git-goto-gutter
  "ww" 'my-narrow-or-widen-dwim
  "wf" 'popup-which-function)

;; Please check "init-ediff.el" which contains `my-space-leader-def' code too
(my-space-leader-def
  "n" (lambda ()
        (interactive)
        (if (derived-mode-p 'diff-mode) (my-search-next-diff-hunk)
          (my-search-next-merge-conflict)))
  "p" (lambda ()
        (interactive)
        (if (derived-mode-p 'diff-mode) (my-search-prev-diff-hunk)
          (my-search-prev-merge-conflict)))
  "dd" 'pwd
  "mf" 'mark-defun
  "xc" 'save-buffers-kill-terminal ; not used frequently
  "ss" 'wg-create-workgroup ; save windows layout
  "sc" 'shell-command
  "ll" 'wg-open-workgroup ; load windows layout

  "jj" 'scroll-other-window
  "kk" 'scroll-other-window-up
  "hh" 'my-random-favorite-color-theme
  "lt" 'my-load-theme
  "yy" 'my-hydra-zoom/body
  "ii" 'my-toggle-indentation
  "g" 'my-hydra-git/body)

(my-semicolon-leader-def
  ;; Search character(s) at the beginning of word
  ;; See https://github.com/abo-abo/avy/issues/70
  ;; You can change the avy font-face in ~/.custom.el:
  ;;  (with-eval-after-load 'avy
  ;;    (set-face-attribute 'avy-lead-face-0 nil :foreground "black")
  ;;    (set-face-attribute 'avy-lead-face-0 nil :background "#f86bf3"))
  ";" 'ace-pinyin-jump-char-2
  "w" 'mybigword-big-words-in-current-window
  "s" 'avy-goto-word-or-subword-1
  "a" 'avy-goto-char-timer
  "db" 'my-dict-complete-definition ; details
  "dt" 'my-dict-simple-definition ; summary
  "dd" 'my-lookup-dict-org
  "mm" 'my-lookup-doc-in-man
  "gh" 'my-browser-hacker-search ; code search in all engines with firefox
  )

(provide 'init-leader)
;;; init-leader.el ends here

;; General expands the selected engine's keymaps into each binding.
;; Local Variables:
;; no-byte-compile: t
;; End:
