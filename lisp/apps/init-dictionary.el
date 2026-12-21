;;; init-dictionary.el --- dictonary setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(autoload 'mybigword-show-big-words-from-file "mybigword" "" t)
(autoload 'mybigword-show-big-words-from-current-buffer "mybigword" "" t)
(autoload 'mybigword-play-video-of-word-at-point "mybigword" "" t)
(autoload 'mybigword-pronounce-word "mybigword" "" t)
(autoload 'mybigword-show-image-of-word "mybigword" "" t)
(autoload 'mybigword-big-words-in-current-window "mybigword" "" t)
(autoload 'mybigword-video2mp3 "mybigword" "" t)
(autoload 'dictionary-new-search "dictionary" "" t)

(defvar my-dict-buffer-name "*MYDICT*"
  "The buffer buffer of my dictionary lookup.")

;; {{ Please provide directory and dictionary file base name
;; English => Chinese
(defvar my-dict-simple
  '("~/.stardict/dic/stardict-langdao-ec-gb-2.4.2" "langdao-ec-gb"))

;; WordNet English => English
(defvar my-dict-complete
  '("~/.stardict/dic/stardict-dictd_www.dict.org_wn-2.4.2" "dictd_www.dict.org_wn"))
;; }}

(defvar my-dict-simple-cache nil "Internal variable.")
(defvar my-dict-complete-cache nil "Internal variable.")

(defun my-dict-prompt-input ()
  "Prompt input for translate."
  (let* ((initial  (if (use-region-p)
                       (buffer-substring-no-properties (region-beginning)
                                                       (region-end))
                     (thing-at-point 'word)))
         (word (read-string (format "Word (%s): " (or initial ""))
                            nil
                            nil
                            initial)))
    (when (and word (not (string-empty-p (string-trim word))))
      (downcase (string-trim word)))))

(defun my-dict-quit-window ()
  "Quit window."
  (interactive)
  (quit-window t))

(defmacro my-dict-search-detail (word dict cache)
  "Return WORD's definition with DICT, CACHE."
  `(when (and ,word (not (string-empty-p ,word)))
     (my-ensure 'stardict)
     (unless ,cache
       (setq ,cache
             (stardict-open (nth 0 ,dict) (nth 1 ,dict) t)))
     (stardict-lookup ,cache ,word)))

(defun my-dict-complete-definition ()
  "Show dictionary lookup in buffer."
  (interactive)
  (let* ((word (my-dict-prompt-input))
         (def (my-dict-search-detail word my-dict-complete my-dict-complete-cache))
         buf
         win)
    (when def
      (setq buf (get-buffer-create my-dict-buffer-name))
      (with-current-buffer buf
        (let ((inhibit-read-only t))
          (erase-buffer)
          (insert def)
          (goto-char (point-min))
          (setq buffer-read-only t))

        ;; quit easily
        (local-set-key (kbd "q") #'my-dict-quit-window)
        (when (bound-and-true-p evil-local-mode)
          (evil-local-set-key 'normal "q" #'my-dict-quit-window)))

      (unless (eq (current-buffer) buf)
        (if (null (setq win (get-buffer-window buf)))
            (switch-to-buffer-other-window buf)
          (select-window win))))))

(defun my-dict-simple-definition ()
  "Show dictionary lookup in popup."
  (interactive)
  (let* ((word (my-dict-prompt-input))
         (def (my-dict-search-detail word my-dict-simple my-dict-simple-cache)))
    (when def
      (my-ensure 'popup)
      (popup-tip def))))

(defhydra my-hydra-search ()
  "
_b_ English => English
_t_ English => Chinese
_d_ dict.org
_m_ Man
"
  ("b" my-dict-complete-definition)
  ("t" my-dict-simple-definition)
  ("d" my-lookup-dict-org)
  ("m" my-lookup-doc-in-man)
  ("q" nil))
(global-set-key (kbd "C-c C-s") 'my-hydra-search/body)

;; {{ use dictionary to find big word definition
(defvar my-dict-org-head-level 2)
(defun my-dict-format-bigword (word zipf)
  "Format WORD and ZIPF."
  (let* (rlt def)
    (local-require 'stardict)
    ;; 2 level org format
    (condition-case nil
        (progn
          (setq def (my-dict-search-detail word my-dict-complete my-dict-complete-cache))
          (setq def (replace-regexp-in-string "^-->.*" "" def))
          (setq def (replace-regexp-in-string "[\n\r][\n\r]+" "" def))
          (setq rlt (format "%s %s (%s)\n%s\n"
                            (make-string my-dict-org-head-level ?*)
                            word
                            zipf
                            def)))
      (error nil))
    rlt))

(defun my-lookup-bigword-definition-in-buffer ()
  "Look up big word definitions."
  (interactive)
  (local-require 'mybigword)
  (let* ((mybigword-default-format-function 'my-dict-format-bigword))
    (mybigword-show-big-words-from-current-buffer)))
;; }}

;; {{ dictionary setup
(defun my-lookup-dict-org ()
  "Look up word in dict.org."
  (interactive)
  (let* ((word (my-use-selected-string-or-ask "Input word for dict.org:")))
    (when word
      (dictionary-new-search (cons word dictionary-default-dictionary)))))
;; }}

(defconst my-dictionary-launcher-heads
  '(("vv" mybigword-pronounce-word "Pronounce word" :column "Study")
    ("W" my-lookup-bigword-definition-in-buffer "Big word list")
    ("vi" mybigword-play-video-of-word-at-point "Play word's video")
    ("im" mybigword-show-image-of-word "Image of word")
    ("w" mybigword-big-words-in-current-window "Select big word")))

(my-semicolon-leader-def
  "w" 'mybigword-big-words-in-current-window
  "db" 'my-dict-complete-definition ; details
  "dt" 'my-dict-simple-definition ; summary
  "dd" 'my-lookup-dict-org)

(provide 'init-dictionary)
;;; init-dictionary.el ends here
