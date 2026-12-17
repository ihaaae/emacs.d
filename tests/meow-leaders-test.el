;;; meow-leaders-test.el --- Shared shortcut contract  -*- lexical-binding: t -*-

(require 'ert)

;; Snapshot of the shared keys before migration (a32560a), including the
;; intentional Meow substitutions.  Keep independent of the active keymaps.
(defconst my-meow-expected-leaders
  '((","
     "," evilnc-comment-or-uncomment-lines "/" my-toggle-input-method
     "bf" beginning-of-defun "bu" backward-up-list "ef" end-of-defun
     "m" point-to-register "em" shellcop-erase-buffer "eb" eval-buffer "ee" eval-expression
     "aa" copy-to-x-clipboard "aw" ace-swap-window "af" ace-delete-other-windows
     "ac" aya-create "ae" my-aya-expand "ah" my-aya-expand-from-history "ad" aya-delete-from-history
     "pp" paste-from-x-clipboard "xg" magit-status "xp" magit-dispatch "xd" magit-file-dispatch
     "sb" my-current-string-beginning "se" my-current-string-end "su" vundo
     "kc" my-kill-ring-to-clipboard "fn" cp-filename-of-current-buffer
     "fc" cp-filename-and-content-of-current-buffer "fp" cp-fullpath-of-current-buffer
     "fw" my-single-window-and-toggle-follow-mode "rp" cp-root-relative-path-of-current-buffer
     "dj" dired-jump "xo" ace-window "ff" my-toggle-full-window "ip" find-file-in-project
     "tt" find-file-in-current-directory "jj" find-file-in-project-at-point
     "kk" find-file-in-project-by-selected "kn" find-file-with-similar-name
     "kd" find-directory-in-project-by-selected "k/" find-file-other-window
     "hf" find-function "hh" hs-toggle-hiding "tr" my-cleanup-buffer-safe
     "tff" toggle-frame-fullscreen "tfm" toggle-frame-maximized
     "ci" evilnc-comment-or-uncomment-lines "cl" evilnc-quick-comment-or-uncomment-to-the-line
     "cc" evilnc-copy-and-comment-lines "cp" my-evilnc-comment-or-uncomment-paragraphs
     "ct" evilnc-comment-or-uncomment-html-tag "ic" my-imenu-comments
     "wh" windmove-left "wl" windmove-right "wk" windmove-up "wj" windmove-down
     "rv" my-rename-thing-at-point "ag" ast-grep-rewrite "as" ast-grep-search
     "nm" js2hl-add-namespace-to-thing-at-point "rb" my-meow-replace-in-buffer
     "rt" fastctags-nav-recent-tag "ft" fastctags-nav-find-tag "yy" my-browse-kill-ring
     "gf" my-git-find-file "gg" my-git-grep "gd" ffip-show-diff-by-description
     "vv" xref-find-definitions "sh" my-select-from-search-text-history
     "runjs" run-js "runpy" run-python "jsr" js-comint-send-region "jsb" my-js-clear-send-buffer
     "bb" my-switch-to-previous-buffer "kb" kill-buffer-and-window "bk" kill-buffer-and-window
     "ii" consult-imenu "tm" my-git-timemachine "op" compile "c$" org-archive-subtree
     "c<" org-do-promote "c>" org-do-demote "cxi" org-clock-in "cxo" org-clock-out
     "cxr" org-clock-report "qq" fastctags-grep "dd" fastctags-grep-current-directory
     "dc" my-grep-pinyin-in-current-directory "dg" my-grep-pinyin-in-project "rr" my-recentf
     "da" diff-lisp-mark-selected-text-as-a "db" diff-lisp-diff-a-and-b
     "di" evilmi-delete-items "si" evilmi-select-items "jp" my-print-json-path
     "x0" delete-window "x1" delete-other-windows "x2" split-window-vertically
     "x3" split-window-horizontally "s0" delete-window "s1" delete-other-windows
     "s2" split-window-vertically "s3" split-window-horizontally "oo" delete-other-windows
     "cr" my-windows-setup "uu" my-transient-winner-undo "fr" cmd-rewind-resume
     "vr" vertico-repeat "ss" :anonymous "sf" shellcop-search-in-shell-buffer-of-other-window
     "fb" my-spell-check-buffer "fe" flyspell-goto-next-error "fa" flyspell-auto-correct-word
     "og" org-agenda "otl" org-toggle-link-display "ar" align-regexp
     "wrn" httpd-restart-now "wrd" httpd-restart-at-default-directory
     "0" winum-select-window-0-or-10 "1" winum-select-window-1 "2" winum-select-window-2
     "3" winum-select-window-3 "4" winum-select-window-4 "5" winum-select-window-5
     "6" winum-select-window-6 "7" winum-select-window-7 "8" winum-select-window-8
     "9" winum-select-window-9 "xm" execute-extended-command "xx" er/expand-region
     "xb" consult-buffer "xf" find-file "x/" find-file-other-window "xh" mark-whole-buffer
     "xk" kill-buffer "xs" save-buffer "xz" my-switch-to-shell "vf" my-vc-rename-file-and-buffer
     "vc" my-vc-copy-file-and-rename-buffer "xv" vc-next-action "va" git-add-current-file
     "vk" git-checkout-current-file "vg" vc-annotate "vm" vc-msg-show "v=" git-gutter:popup-hunk
     "yp" cliphist-paste-item "yu" cliphist-select-item "ih" my-git-goto-gutter
     "ww" my-narrow-or-widen-dwim "wf" popup-which-function)
    (" "
     "n" :anonymous "p" :anonymous "dd" pwd "mf" mark-defun "xc" save-buffers-kill-terminal
     "ss" wg-create-workgroup "sc" shell-command "ll" wg-open-workgroup
     "jj" scroll-other-window "kk" scroll-other-window-up "hh" my-random-favorite-color-theme
     "lt" my-load-theme "yy" my-hydra-zoom/body "ii" my-toggle-indentation "g" my-hydra-git/body)
    (";"
     ";" ace-pinyin-jump-char-2 "w" mybigword-big-words-in-current-window
     "s" avy-goto-word-or-subword-1 "a" avy-goto-char-timer "db" my-dict-complete-definition
     "dt" my-dict-simple-definition "dd" my-lookup-dict-org "mm" my-lookup-doc-in-man
     "gh" my-browser-hacker-search)))

(ert-deftest my-meow-shared-leaders ()
  (with-temp-buffer
    (text-mode)
    (should-not (featurep 'evil))
    (insert "selected")
    (dolist (selected '(nil t))
      (when selected (push-mark (point-min) t t))
      (should (eq (use-region-p) selected))
      (let (keys)
        (dolist (group my-meow-expected-leaders)
          (cl-loop for (suffix expected) on (cdr group) by #'cddr
                   for key = (concat (car group) suffix)
                   for actual = (key-binding key)
                   do (push key keys)
                   (ert-info ((format "Key %s, selection %s" (key-description key) selected))
                     (should (commandp actual))
                     (if (eq expected :anonymous)
                         (should-not (symbolp actual))
                       (should (eq actual expected))))))
        (should (= 172 (length (delete-dups keys))))))))

;; The remaining anonymous binding, ,ss, is exercised by the filename test.
(ert-deftest my-meow-conflict-leaders ()
  (with-temp-buffer
    (text-mode)
    (cl-letf (((symbol-function 'my-search-next-merge-conflict) (lambda () 'next))
              ((symbol-function 'my-search-prev-merge-conflict) (lambda () 'previous))
              ((symbol-function 'my-search-next-diff-hunk) (lambda () 'next-hunk))
              ((symbol-function 'my-search-prev-diff-hunk) (lambda () 'previous-hunk)))
      (should (eq (call-interactively (key-binding " n")) 'next))
      (should (eq (call-interactively (key-binding " p")) 'previous))
      (js2-mode)
      (should (eq (call-interactively (key-binding " N")) 'next))
      (diff-mode)
      ;; Diff starts in Motion, where SPC belongs to the major mode.
      (meow-normal-mode 1)
      (should (eq (call-interactively (key-binding " n")) 'next-hunk))
      (should (eq (call-interactively (key-binding " p")) 'previous-hunk)))))

;;; meow-leaders-test.el ends here
