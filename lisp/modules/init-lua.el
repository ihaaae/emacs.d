;;; init-lua.el --- Lua configuration  -*- lexical-binding: t -*-

;;; Code:

(require-package 'lua-mode)

(autoload 'roblox-mode "roblox-mode" nil t)

(my-add-auto-mode 'lua-mode "\\.luau?\\'")

;; {{ lua
(defun my-lua-mode-setup ()
  "Set up lua script."
  ;; extract event handler
  (push '("Handler" "^[ \t]*\\([a-zA-Z_.0-9]+\\):Connect(function" 1) imenu-generic-expression))
(add-hook 'lua-mode-hook #'my-lua-mode-setup)

(with-eval-after-load 'apheleia
  ;; 1. Define the formatter command
  (setf (alist-get 'stylua apheleia-formatters)
        '("stylua"
          "--search-parent-directories"
          "--stdin-filepath" filepath
          "-"))
  ;; 2. Map major modes to that formatter
  (setf (alist-get 'lua-mode apheleia-mode-alist) 'stylua)
  (setf (alist-get 'luau-mode apheleia-mode-alist) 'stylua))
;; }}

(provide 'init-lua)
;;; init-lua.el ends here
