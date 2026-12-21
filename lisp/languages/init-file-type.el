;;; init-file-type.el --- autoload major mode per file  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'csv-mode)
(require-package 'kotlin-mode)
(require-package 'yaml-mode)
(require-package 'textile-mode)
(require-package 'groovy-mode)
(require-package 'adoc-mode) ; asciidoc files
(require-package 'vimrc-mode)
(require-package 'rust-mode)
(require-package 'graphql-mode)
(require-package 'dockerfile-mode)
(require-package 'glsl-mode)
(require-package 'rvm)

(autoload 'rainbow-mode "rainbow-mode" nil t)
(autoload 'csv-nav-mode "csv-nav-mode" "Major mode for navigating comma-separated value files." t)
(autoload 'csv-mode "csv-mode" "Major mode for comma-separated value files." t)
(autoload 'textile-mode "textile-mode" "Mode for editing Textile documents" t)

;;; {{ shell and conf
(my-add-auto-mode 'conf-mode
                  "\\.[^b][^a][a-zA-Z]*rc\\'"
                  "zathurarc\\'"
                  "\\.aspell\\.en\\.pws\\'"
                  "\\.i3/config-base\\'"
                  "\\.config/systemd/user/.*\\.\\(service\\|timer\\)\\'"
                  "\\mimeapps\\.list\\'"
                  "\\.editorconfig\\'"
                  "\\.meta\\'"
                  "\\.env[0-9a-z.-]*\\'" ; ".env" or ".env.local"
                  "PKGBUILD\\'" ; archlinux
                  "\\.pgpass\\'"
                  "\\.?muttrc\\'"
                  "\\.mailcap\\'"
                  "default\\.pa\\'" ; pulseaudio configuration file
                  "yarn\\.lock\\'")
;; }}


;; {{ ruby
(my-add-auto-mode 'ruby-mode
                  "\\.\\(rb\\|rake\\|rxml\\|rjs\\|irbrc\\|builder\\|ru\\|gemspec\\)\\'"
                  "\\(Rakefile\\|Gemfile\\)\\'")

;; }}

;; {{ perl
;; Use cperl-mode instead of the default perl-mode
(my-add-auto-mode 'cperl-mode
                  "\\.\\([pP][Llm]\\|al\\)\\'")

(my-add-interpreter-mode 'cperl-mode "perl5?\\|minperl")
;; }}

(my-add-auto-mode 'text-mode
                  "TAGS\\'"
                  "tags\\'"
                  "\\.bash_history\\'"
                  "\\.ctags\\'")

(my-add-auto-mode 'java-mode
                  ;; java
                  "\\.aj\\'"
                  ;; makefile
                  "\\.ninja\\'" )

(my-add-auto-mode 'groovy-mode
                  "\\.groovy\\'"
                  "\\.gradle\\'" )

(my-add-auto-mode 'sh-mode
                  "\\.bash\\(_profile\\|rc\\.local\\|rc\\)?\\'"
                  "\\.z?sh\\'")

(my-add-auto-mode 'cmake-mode
                  "CMakeLists\\.txt\\'"
                  "\\.cmake\\'" )

;; vimrc
(my-add-auto-mode 'vimrc-mode "\\.?vim\\(rc\\)?\\'")

(my-add-auto-mode 'csv-mode "\\.[Cc][Ss][Vv]\\'")

(my-add-auto-mode 'rust-mode "\\.rs\\'")

;; {{ verilog
(autoload 'verilog-mode "verilog-mode" "Verilog mode" t )
(my-add-auto-mode 'verilog-mode "\\.[ds]?vh?\\'")
;; }}

(my-add-auto-mode 'adoc-mode "\\.adoc\\'")

(my-add-auto-mode 'texile-mode "\\.textile\\'")

(my-add-auto-mode 'tcl-mode "Portfile\\'")

(my-add-auto-mode 'dockerfile-mode
                  "Dockerfile"
                  "\\.dockerfile"
                  "Containerfile")
(put 'dockerfile-image-name 'safe-local-variable #'stringp)

;; {{ csv
(setq csv-separators '("," ";" "|" " "))
;; }}

(with-eval-after-load 'yaml-mode
  (setq yaml-imenu-generic-expression
        '((nil  "^\\(:?[0-9a-zA-Z_-]+\\):" 1)
          (nil  "^ *\\([A-Z][0-9A-Z_-]+\\):" 1))))

(provide 'init-file-type)
;;; init-file-type.el ends here
