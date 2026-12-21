;;; init-windows.el --- sub-windows setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'winum)
(require-package 'buffer-move)
(require-package 'ace-window)

(autoload 'workgroups-mode "workgroups2" nil t)
(autoload 'wg-create-workgroup "workgroups2" nil t)
(autoload 'wg-open-workgroup "workgroups2" nil t)
(autoload 'buf-move-left "buffer-move" "move buffer" t)
(autoload 'buf-move-right "buffer-move" "move buffer" t)
(autoload 'buf-move-up "buffer-move" "move buffer" t)
(autoload 'buf-move-down "buffer-move" "move buffer" t)

(defvar my-mac-font-size 16
  "Font size in points for a Mac display with a 1080-point short edge.")

(defun my-mac-adjust-frame-font (frame)
  "Scale FRAME's font using its monitor's logical size, not Retina pixels."
  (when (and (eq (window-system frame) 'mac) (not (frame-parent frame))
             (not (frame-parameter frame 'tooltip)))
    (when-let* ((geometry (frame-monitor-attribute 'geometry frame)))
      (let* ((short-edge (min (nth 2 geometry) (nth 3 geometry)))
             (height (* 10 (max 12 (round (* my-mac-font-size short-edge) 1080)))))
        (unless (equal height (frame-parameter frame 'my-mac-font-height))
          (let ((frame-inhibit-implied-resize t))
            (set-face-attribute 'default frame :height height))
          (set-frame-parameter frame 'my-mac-font-height height))))))

(defun my-mac-adjust-frame-fonts ()
  "Update Mac frames after a display change without a frame move."
  (mapc #'my-mac-adjust-frame-font (frame-list)))

(when (featurep 'mac)
  (add-hook 'after-make-frame-functions #'my-mac-adjust-frame-font)
  (add-hook 'move-frame-functions #'my-mac-adjust-frame-font)
  ;; Mac Port does not always report resolution changes to Emacs.
  (run-with-idle-timer 1 t #'my-mac-adjust-frame-fonts)
  (my-mac-adjust-frame-fonts))

;; Navigate window layouts with "C-c <left>" and "C-c <right>"
(my-run-with-idle-timer 2 #'winner-mode)

;; @see https://emacs-china.org/t/emacs-builtin-mode/11937/63
;; press u undo and r to redo
(defun my-transient-winner-undo ()
  "Transient version of `winner-undo'."
  (interactive)
  (my-setup-extra-keymap '(("u" winner-undo)
                           ("r" winner-redo))
                         "Winner: [u]ndo [r]edo [q]uit"
                         'winner-undo))

(global-set-key (kbd "C-x 4 u") 'my-transient-winner-undo)

(global-set-key (kbd "C-x 2") 'split-window-vertically)
(global-set-key (kbd "C-x 3") 'split-window-horizontally)

(defun scroll-other-window-up ()
  "Scroll window up."
  (interactive)
  (scroll-other-window '-))

(defun my-toggle-two-split-window ()
  "Toggle two window layout vertically or horizontally."
  (interactive)
  (when (= (count-windows) 2)
    (let* ((this-win-buffer (window-buffer))
           (next-win-buffer (window-buffer (next-window)))
           (this-win-edges (window-edges (selected-window)))
           (next-win-edges (window-edges (next-window)))
           (this-win-2nd (not (and (<= (car this-win-edges)
                                       (car next-win-edges))
                                   (<= (cadr this-win-edges)
                                       (cadr next-win-edges)))))
           (splitter
            (if (= (car this-win-edges)
                   (car (window-edges (next-window))))
                'split-window-horizontally
              'split-window-vertically)))
      (delete-other-windows)
      (let* ((first-win (selected-window)))
        (funcall splitter)
        (if this-win-2nd (other-window 1))
        (set-window-buffer (selected-window) this-win-buffer)
        (set-window-buffer (next-window) next-win-buffer)
        (select-window first-win)
        (if this-win-2nd (other-window 1))))))

;; https://github.com/abo-abo/ace-window
;; `M-x ace-window ENTER m` to swap window
(global-set-key (kbd "C-x o") 'ace-window)
;; (global-set-key (kbd "C-x C-o") 'ace-window) ;; ffip is useless
(with-eval-after-load 'ace-window
  (setq aw-background nil)
  (setq aw-char-position 'top-left)
  (setq aw-keys '(?a ?s ?d ?f ?g ?h ?j ?k ?l)))

;; {{ move focus between sub-windows
(setq winum-keymap
      (let ((map (make-sparse-keymap)))
        (define-key map (kbd "M-0") 'winum-select-window-0-or-10)
        (define-key map (kbd "M-1") 'winum-select-window-1)
        (define-key map (kbd "M-2") 'winum-select-window-2)
        (define-key map (kbd "M-3") 'winum-select-window-3)
        (define-key map (kbd "M-4") 'winum-select-window-4)
        (define-key map (kbd "M-5") 'winum-select-window-5)
        (define-key map (kbd "M-6") 'winum-select-window-6)
        (define-key map (kbd "M-7") 'winum-select-window-7)
        (define-key map (kbd "M-8") 'winum-select-window-8)
        map))

(with-eval-after-load 'winum
  (setq winum-mode-line-position 0
        winum-scope 'frame-local))
(my-run-with-idle-timer 0.5 #'winum-mode)
;; }}

(defun my-toggle-full-window()
  "Toggle full view of selected window."
  (interactive)
  ;; @see http://www.gnu.org/software/emacs/manual/html_node/elisp/Splitting-Windows.html
  (if (window-parent)
      (delete-other-windows)
    (winner-undo)))

(defun my-windows-setup ()
  "Setup windows."
  (interactive)
  (my-setup-extra-keymap '(("k" enlarge-window)
                           ("j" shrink-window)
                           ("l" enlarge-window-horizontally)
                           ("h" shrink-window-horizontally)
                           ("b" balance-windows)
                           ("t" my-toggle-two-split-window)
                           ("c" kill-window))
                         "Window: [r]oate [t]oggle-split [hjkl]resize [b]alance [c]lose [q]uit"
                         nil))
(global-set-key (kbd "C-c C-r") 'my-windows-setup)

(defun my-single-window-and-toggle-follow-mode ()
  "Toggle `follow-mode' with side-by-side windows.
If it's off, split window right and enable it.
If it's on, disable it and restore single window."
  (interactive)
  (cond
   ((bound-and-true-p follow-mode)
    (follow-mode -1)
    (delete-other-windows)
    (message "Follow mode disabled"))
   (t
    (delete-other-windows)
    (split-window-right)
    (follow-mode 1)
    (message "Follow mode enabled"))))

;; {{ @see https://github.com/abo-abo/hydra/wiki/Window-Management

;; helpers from https://github.com/abo-abo/hydra/blob/master/hydra-examples.el
(defun hydra-move-split-left (arg)
  "Move window split left with ARG."
  (interactive "p")
  (if (let* ((windmove-wrap-around))
        (windmove-find-other-window 'right))
      (shrink-window-horizontally arg)
    (enlarge-window-horizontally arg)))

(defun hydra-move-split-right (arg)
  "Move window split right with ARG."
  (interactive "p")
  (if (let* ((windmove-wrap-around))
        (windmove-find-other-window 'right))
      (enlarge-window-horizontally arg)
    (shrink-window-horizontally arg)))

(defun hydra-move-split-up (arg)
  "Move window split up with ARG."
  (interactive "p")
  (if (let* ((windmove-wrap-around))
        (windmove-find-other-window 'up))
      (enlarge-window arg)
    (shrink-window arg)))

(defun hydra-move-split-down (arg)
  "Move window split down with ARG."
  (interactive "p")
  (if (let* ((windmove-wrap-around))
        (windmove-find-other-window 'up))
      (shrink-window arg)
    (enlarge-window arg)))

(defhydra my-hydra-window ()
  "
Movement^^   ^Split^         ^Switch^     ^Resize^
-----------------------------------------------------
_h_ Left     _v_ertical      _b_uffer     _q_ X left
_j_ Down     _x_ horizontal  _f_ind files _w_ X Down
_k_ Top      _z_ undo        _a_ce 1      _e_ X Top
_l_ Right    _Z_ reset       _s_wap       _r_ X Right
_F_ollow     _D_elete Other  _S_ave       max_i_mize
_SPC_ cancel _o_nly this     _d_elete
"
  ("h" windmove-left)
  ("j" windmove-down)
  ("k" windmove-up)
  ("l" windmove-right)
  ("q" hydra-move-split-left)
  ("w" hydra-move-split-down)
  ("e" hydra-move-split-up)
  ("r" hydra-move-split-right)
  ("b" switch-buffer)
  ("f" find-file)
  ("F" my-single-window-and-toggle-follow-mode)
  ("a" (ace-window 1))
  ("v" (lambda ()
         (interactive)
         (split-window-right)
         (windmove-right)))
  ("x" (lambda ()
         (interactive)
         (split-window-below)
         (windmove-down)))
  ("s" (ace-window 4))
  ("S" save-buffer)
  ("d" delete-window)
  ("D" (ace-window 16))
  ("o" delete-other-windows)
  ("i" ace-delete-other-windows)
  ("z" (progn
         (winner-undo)
         (setq this-command 'winner-undo)))
  ("Z" winner-redo)
  ("SPC" nil))
(global-set-key (kbd "C-c C-w") 'my-hydra-window/body)
;; }}

(my-comma-leader-def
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

  "ff" 'my-toggle-full-window ; like Win+F in i3
  "uu" 'my-transient-winner-undo
  ;; Ace Window, window layouts and frame toggles.
  "aw" 'ace-swap-window
  "af" 'ace-maximize-window
  "fw" 'my-single-window-and-toggle-follow-mode
  "cr" 'my-windows-setup
  "tff" 'toggle-frame-fullscreen
  "tfm" 'toggle-frame-maximized)

(my-space-leader-def
  ;; Repeat Evil's j/k directions to scroll the other window.
  "jj" 'scroll-other-window
  "kk" 'scroll-other-window-up

  "ss" 'wg-create-workgroup
  "ll" 'wg-open-workgroup)

(my-comma-leader-def
  "xo" 'ace-window)

(provide 'init-windows)
;;; init-windows.el ends here
