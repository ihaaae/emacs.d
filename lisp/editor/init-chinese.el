;;; init-chinese.el --- Chinese fonts and pinyin sorting  -*- lexical-binding: t -*-

;;; Code:

(autoload 'my-chinese-sort-words "my-chinese" "")
(autoload 'my-chinese-compare "my-chinese" "")

(when (and my-linux-p (fboundp 'set-fontset-font))
  (dolist (script '(han cjk-misc))
    (set-fontset-font t script (font-spec :family "Noto Sans Mono CJK SC") nil 'prepend)))

(provide 'init-chinese)
;;; init-chinese.el ends here
