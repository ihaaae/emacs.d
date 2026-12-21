;;; my-byte-compile.el --- syntax check the code  -*- lexical-binding: t -*-

;; Copyright (C) 2022 Chen Bin
;;
;; Author: Chen Bin <chenbin.sh@gmail.com>

;; This file is NOT part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation; either version 3, or (at your option)
;; any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program; if not, see <https://www.gnu.org/licenses/>.

;;; Commentary:
;;  Syntax check the code.  It's used in Emacs cli.
;;

;;; Code:

(require 'find-lisp)
(require 'scroll-bar)
(when (featurep 'init-browser) (require 'eww))
(require 'ibuffer)
(require 'org)
(require 'diff-mode)
(require 'cliphist)
(require 'eacl)
(require 'tramp)
(require 'dired)
(when (featurep 'init-term-mode) (require 'shellcop))
(require 'fastctags)
(when (featurep 'init-writing) (require 'typewriter-mode))
(when (featurep 'init-emms)
  (require 'emms)
  (require 'emms-playlist-mode))
(when (featurep 'init-gnus)
  (require 'gnus)
  (require 'gnus-sum)
  (require 'gnus-msg)
  (require 'gnus-topic)
  (require 'gnus-art)
  (when (featurep 'init-org) (require 'org-mime)))
(require 'magit)
(require 'magit-refs)
(require 'git-link)
(require 'ace-window)
(require 'js2-mode)
(require 'yasnippet)
(require 'ediff)
(require 'company)
(require 'evil-nerd-commenter)
(require 'git-timemachine)
(when (featurep 'init-calendar) (require 'cal-china-x))
(when (featurep 'init-spelling) (require 'wucuo))
(require 'web-mode)
(when (featurep 'init-contacts)
  (require 'bbdb)
  (require 'gmail2bbdb))
(when (featurep 'init-pdf) (require 'pdf-tools))
(require 'recentf)
(require 'bookmark)
(require 'find-file-in-project)
(require 'flymake)
(require 'elec-pair)
(require 'rjsx-mode)
(when (featurep 'init-httpd) (require 'simple-httpd))
(require 'vc)
(when (featurep 'init-dictionary) (require 'stardict))
(require 'wgrep)
(when (featurep 'init-dictionary) (require 'mybigword))
(require 'yaml-mode)
(require 'octave)
(require 'undo-fu)
(when (featurep 'init-writing) (require 'wc-mode))
(require 'exec-path-from-shell)
(when (featurep 'init-dictionary) (require 'dictionary))
(require 'company-ispell)
(when (featurep 'init-science) (require 'ob-sagemath))

(when (featurep 'init-ai) (require 'gptel))

(dolist (dir '("core" "modules"))
  (dolist (file (directory-files (expand-file-name dir my-lisp-dir) t "\\`init-.*\\.el\\'"))
    (let ((feature (intern (file-name-base file))))
      (when (or (featurep feature) (eq feature 'init-ediff))
        (unless (byte-compile-file file)
          (error "Failed to compile %s" file))))))

(provide 'my-byte-compile)
;;; my-byte-compile.el ends here
