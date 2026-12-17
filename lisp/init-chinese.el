;;; init-chinese.el --- Flypy input with Rimel  -*- lexical-binding: t -*-

;;; Commentary:
;; See tools/setup-rime.sh for the native module and local dictionaries.

;;; Code:

(defvar liberime-user-data-dir)
(defvar liberime-module-file)
(defvar rimel-schema)
(defvar rimel-inline-preedit)
(defvar rimel-candidate-show-preedit)
(defvar rimel-show-candidate)
(defvar rimel-posframe-style)
(defvar rimel-posframe-properties)
(defvar rimel-posframe-min-width)
(defvar rimel-page-indicator-format)
(defvar rimel-candidate-label-format)
(defvar rimel-disable-predicates)
(defvar rimel--current-input-key)
(defvar rimel-keymap)
(declare-function evil-insert-state "evil-states")
(declare-function evil-insert-state-p "evil-states")

(setq default-input-method "rimel"
      liberime-user-data-dir (locate-user-emacs-file "var/rime/")
      rimel-schema "flypy"
      rimel-inline-preedit t
      rimel-candidate-show-preedit nil
      rimel-posframe-style 'horizontal)
(when my-macos-p
  (setq liberime-module-file (locate-user-emacs-file "var/liberime-core.dylib")))

(defun my-rimel-display-candidates (input-method key)
  "Choose the candidate display for the frame that received KEY."
  (let* ((gui (display-graphic-p))
         (rimel-show-candidate (if gui 'posframe 'prompt))
         ;; Rimel replaces the label face on the selected candidate.
         (rimel-candidate-label-format (if gui (propertize "%d " 'display '(height 0.75)) "%d "))
         (rimel-page-indicator-format (if gui "" rimel-page-indicator-format)))
    (funcall input-method key)))

(with-eval-after-load 'rimel
  (advice-add 'rimel-input-method :around #'my-rimel-display-candidates)
  ;; Squirrel's lamb palette uses BGR: 0xD05B21 is RGB #215BD0.
  (setq rimel-posframe-min-width 1
        rimel-posframe-properties (if my-macos-p
                                      '(:border-width 4 :font "PingFang SC-16")
                                    '(:border-width 4)))
  (face-spec-set 'rimel-preedit-face
                 '((((type graphic)) :inherit default :underline (:color "#007AFF" :position t))))
  (face-spec-set 'rimel-posframe-face
                 '((((type graphic)) :background "#FFFFFF" :foreground "#333333")))
  (face-spec-set 'rimel-posframe-border-face
                 '((((type graphic)) :background "#FFFFFF")))
  (face-spec-set 'rimel-highlight-face
                 '((((type graphic)) :background "#215BD0" :foreground "#FFFFFF"
                    :box (:line-width 4 :color "#215BD0"))))
  (face-spec-set 'rimel-candidate-label-face
                 '((((type graphic)) :foreground "#888888")))
  ;; Let Insert distinguish a literal comma from the binding , /.
  (add-to-list 'rimel-disable-predicates (lambda () (eq rimel--current-input-key ?,)))
  ;; Terminals send ASCII ESC rather than the graphical <escape> event.
  (add-to-list 'rimel-keymap '(27 . "<escape>")))

(defun my-toggle-input-method ()
  "Toggle input in Insert, or enter Insert with the input method enabled."
  (interactive)
  (when (and my-macos-p (equal default-input-method "rimel")
             (not current-input-method) (not (file-readable-p liberime-module-file)))
    (user-error "Run tools/setup-rime.sh in your Emacs configuration directory first"))
  (let ((enter-insert
         (cond ((and (bound-and-true-p meow-mode)
                     (not (meow-insert-mode-p)) (not (meow-motion-mode-p)))
                #'meow-insert)
               ((and (bound-and-true-p evil-mode) (not (evil-insert-state-p)))
                #'evil-insert-state))))
    (when enter-insert (funcall enter-insert))
    ;; Either engine may already have restored the buffer's input method.
    (unless (and enter-insert current-input-method) (toggle-input-method))))

(defun my-report-input-method (&rest _args)
  "Report an active input method on entering Insert."
  (when current-input-method (message "IME on!")))

(with-eval-after-load 'evil
  (advice-add 'evil-insert-state :after #'my-report-input-method))

(defvar-local my-meow-insert-input-method nil
  "Input method suspended while this buffer is in a Meow command state.")

(defun my-meow-suspend-input-method ()
  "Suspend input on leaving Insert, but not when disabling Meow."
  (when (and (bound-and-true-p meow-mode) current-input-method)
    (setq my-meow-insert-input-method current-input-method)
    (deactivate-input-method)))

(defun my-meow-restore-input-method ()
  "Resume this buffer's input method once on entering Insert."
  (when (and my-meow-insert-input-method (not current-input-method))
    (activate-input-method my-meow-insert-input-method))
  (setq my-meow-insert-input-method nil)
  (my-report-input-method))

(with-eval-after-load 'meow
  (add-hook 'meow-insert-exit-hook #'my-meow-suspend-input-method)
  (add-hook 'meow-insert-enter-hook #'my-meow-restore-input-method)
  ;; Initial state selection skips `meow-switch-state-hook'.
  (add-hook 'meow-normal-mode-hook
            (lambda () (when (meow-normal-mode-p) (my-meow-suspend-input-method))))
  (define-key meow-insert-state-keymap "," #'my-meow-insert-pair))

(global-set-key (kbd "C-\\") 'my-toggle-input-method)

(provide 'init-chinese)
;;; init-chinese.el ends here
