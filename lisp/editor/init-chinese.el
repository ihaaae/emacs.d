;;; init-chinese.el --- Flypy input with Rimel  -*- lexical-binding: t -*-

;;; Commentary:
;; See tools/setup-rime.sh for the native module and local dictionaries.

;;; Code:

(require-package 'posframe)
(require-package 'rimel)

(autoload 'my-chinese-sort-words "my-chinese" "")
(autoload 'my-chinese-compare "my-chinese" "")

(when (and my-linux-p (fboundp 'set-fontset-font))
  (dolist (script '(han cjk-misc))
    (set-fontset-font t script (font-spec :family "Noto Sans Mono CJK SC") nil 'prepend)))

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
  ;; Let General distinguish a literal comma from the Insert binding , /.
  (add-to-list 'rimel-disable-predicates (lambda () (eq rimel--current-input-key ?,)))
  ;; Terminals send ASCII ESC rather than the graphical <escape> event.
  (add-to-list 'rimel-keymap '(27 . "<escape>")))

(defun my-toggle-input-method ()
  "Toggle input in Insert, or enter Insert with the input method enabled."
  (interactive)
  (when (and my-macos-p (equal default-input-method "rimel")
             (not current-input-method) (not (file-readable-p liberime-module-file)))
    (user-error "Run tools/setup-rime.sh in your Emacs configuration directory first"))
  (if (and (my-evil-mode-p) (not (evil-insert-state-p)))
      (progn
        (evil-insert-state)
        ;; Evil may already have restored the buffer's input method.
        (unless current-input-method (toggle-input-method)))
    (toggle-input-method)))

(defun my-report-input-method (&rest _args)
  "Report an active input method on entering Insert."
  (when current-input-method (message "IME on!")))
(advice-add 'evil-insert-state :after #'my-report-input-method)

(global-set-key (kbd "C-\\") 'my-toggle-input-method)

(my-comma-leader-def
  "/" 'my-toggle-input-method)

(general-imap ","
  (general-key-dispatch 'self-insert-command
    :name my-insert-comma-or-toggle-input-method
    :timeout 0.5
    "/" 'my-toggle-input-method))

(provide 'init-chinese)
;;; init-chinese.el ends here
