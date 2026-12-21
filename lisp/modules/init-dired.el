;;; init-dired.el --- dired (file manager)  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'diredfl) ; font lock for `dired-mode'
(require-package 'find-by-pinyin-dired)
(require-package 'sudo-edit)
(require-package 'neotree)

(autoload 'shenshou-download-subtitle "shenshou" "" t)
(autoload 'shenshou-extract-subtitle-from-zip "shenshou" "" t)
(autoload 'shenshou-logout-now "shenshou" "" t)

(defun my-file-usage ()
  "Show file usage in current directory."
  (interactive)
  (message (shell-command-to-string "du -kh")))

(defun my-ediff-files ()
  "@see https://oremacs.com/2017/03/18/dired-ediff/."
  (interactive)
  (let* ((files (dired-get-marked-files))
         (wnd (current-window-configuration)))
    (cond
     ((<= (length files) 2)
      (let* ((file1 (car files))
             (file2 (if (cdr files)
                        (cadr files)
                      (read-file-name
                       "file: "
                       (dired-dwim-target-directory)))))
        (if (file-newer-than-file-p file1 file2)
            (ediff-files file2 file1)
          (ediff-files file1 file2))
        (add-hook 'ediff-after-quit-hook-internal
                  (lambda ()
                    (setq ediff-after-quit-hook-internal nil)
                    (set-window-configuration wnd)))))
     (t
      (error "No more than 2 files should be marked")))))


(defun my-dired-support-program (program pattern)
  "External PROGRAM can open files matching PATTERN."
  (push (list pattern program) dired-guess-shell-alist-user))

;; Run Media Player on multiple videos
(setq async-shell-command-buffer 'new-buffer)

(with-eval-after-load 'dired-x
  (my-dired-support-program (my-guess-media-player-path)
                            (my-file-extensions-to-regexp my-media-file-extensions))

  (my-dired-support-program (if my-linux-p "open")
                            (my-file-extensions-to-regexp '("pdf"
                                                            "pdf.gz"
                                                            "dvi"
                                                            "eps"
                                                            "ps")))

  ;; "e" to extract, "x" to extract with full path
  (my-dired-support-program "7z x"
                            (my-file-extensions-to-regexp '("rar"
                                                            "zip"
                                                            "7z")))

  (my-dired-support-program (if my-linux-p "feh -F" "open")
                            (my-file-extensions-to-regexp my-image-file-extensions))

  (my-dired-support-program (if my-linux-p "libreoffice" "open")
                            (my-file-extensions-to-regexp '("doc"
                                                            "docx"
                                                            "xls"
                                                            "xlsx"
                                                            "odt")))

  (my-dired-support-program "djview" "\\.djvu$")

  (my-dired-support-program "firefox"
                            (my-file-extensions-to-regexp '("xml"
                                                            "xhtml"
                                                            "html"
                                                            "htm"
                                                            "mht"
                                                            "epub"))))

(defvar my-dired-new-file-first-dirs
  '("bt/finished/\\'"
    "bt/torrents?/\\'"
    "documents?/\\'"
    "music/\\'"
    "dwhelper/\\'"
    "downloads?/\\'")
  "Dired directory patterns where newest files are on the top.")

(defun my-dired-mode-hook-setup ()
  "Set up Dired."
  (when (cl-find-if (lambda (regexp)
                      (let ((case-fold-search t))
                        (string-match regexp default-directory)))
                    my-dired-new-file-first-dirs)
    (setq dired-actual-switches "-lat"))

  (dired-hide-details-mode 1)
  (diredfl-mode)
  (unless dired-subdir-alist (dired-build-subdir-alist))
  (local-set-key  "r" 'dired-up-directory)
  (local-set-key  "e" 'my-ediff-files)
  (local-set-key  "/" 'dired-isearch-filenames))
(add-hook 'dired-mode-hook 'my-dired-mode-hook-setup)

;; https://www.emacswiki.org/emacs/EmacsSession which is easier to use
;; See `session-globals-regexp'
;; If the variable is named like "*-history", it will be *automatically* saved.
(defvar my-dired-directory-history nil
  "Recent directories accessed by Dired.")

(defvar my-dired-exclude-directory-regexp nil
  "Dired directories matching this regexp are not added into directory history.")

(defun my-shell-directories-from-fasd ()
  "Directories from fasd (https://github.com/clvv/fasd) in shell."
  (and (executable-find "fasd")
       (my-nonempty-lines (shell-command-to-string "fasd -ld"))))

(defun my-shell-directories-from-z ()
  "Directories from z (https://github.com/rupa/z) in shell."
  (mapcar #'car (shellcop-directories-from-z)))

(defvar my-shell-directory-history-function #'my-shell-directories-from-fasd
  "Return directory history in shell.  Used by `my-recent-directory'.")

(defun my-recent-directory (&optional n)
  "Goto recent directories.
If N is not nil, only list directories in current project."
  (interactive "P")
  (unless recentf-mode (recentf-mode 1))
  (let* ((cands (cl-remove-if-not
                 #'my-file-exists-p
                 (delete-dups
                  (append my-dired-directory-history
                          (mapcar 'file-name-directory recentf-list)
                          (and my-shell-directory-history-function
                               (funcall my-shell-directory-history-function))))))
         (root (ffip-project-root))
         (root-dir (if root (file-truename root))))

    (when (and n root-dir)
      ;; return directories in project root
      (setq cands
            (cl-remove-if-not (lambda (f) (file-in-directory-p f root-dir)) cands)))

    (when my-dired-exclude-directory-regexp
      (setq cands
            (cl-remove-if (lambda (f) (string-match my-dired-exclude-directory-regexp f))
                          cands)))

    (dired (completing-read "Directories: " cands))))

(with-eval-after-load 'dired
  (setq dired-kill-when-opening-new-dired-buffer nil)

  ;; search file name only when focus is over file
  (setq dired-isearch-filenames 'dwim)

  ;; when there is two dired buffer, Emacs will select another buffer
  ;; as target buffer (target for copying files, for example).
  ;; It's similar to windows commander.
  (setq dired-dwim-target t)

  (my-ensure 'dired-x)
  (my-ensure 'dired-aux) ; for `dired-dwim-target-directory'

  (defun my-dired-basename ()
    (file-name-base (car (dired-get-marked-files 'no-dir))))

  (defun my-media-player-subtitle-option (subtitle directory)
    "Return media player option from SUBTITLE under DIRECTORY."
    (or (when subtitle
          (let* ((vobsub-p (string-match "\.sub$" subtitle))
                 (opt (if vobsub-p "-vobsub" "-sub"))
                 (basename (file-name-base subtitle)))
            (format "%s \"%s/%s\""
                    opt
                    directory
                    (if vobsub-p basename
                      (concat basename "." (file-name-extension subtitle))))))
        ""))

  (defun my-detect-subtitle (subtitle &optional search-in-dir)
    "Find SUBTITLE file and return media player option.
If SEARCH-IN-DIR is t, try to find the subtitle by searching in directory."
    (let* ((sub-directory "Subs")
           (subtitle-dir (file-name-as-directory (concat default-directory sub-directory)))
           rlt)
      (cond
       ((file-exists-p (concat subtitle-dir subtitle))
        (setq rlt (my-media-player-subtitle-option subtitle sub-directory)))
       ((and search-in-dir
             (file-exists-p subtitle-dir)
             (fboundp 'string-distance))
        (my-ensure 'find-lisp)
        (let* ((files (find-lisp-find-files-internal subtitle-dir
                                                     (lambda (file dir)
                                                       (and (not (file-directory-p (expand-file-name file dir)))
                                                            (string-match "\\.srt\\|\\.sub$" file)))
                                                     (lambda (dir parent)
                                                       (not (or (string= dir ".")
                                                                (string= dir "..")
                                                                (file-symlink-p (expand-file-name dir parent)))))))
               (target (concat (downcase (file-name-base subtitle)) "english"))
               found
               distance
               (min-distance (length subtitle)))
          ;; find the subtitle whose file name is closest to the original file name
          (when (and files (> (length files) 0))
            (dolist (f files)
              (setq distance (string-distance target (downcase (file-name-base f))))
              (when (< distance min-distance)
                (setq min-distance distance)
                (setq found f)))
            (setq rlt (my-media-player-subtitle-option found sub-directory))))))
      rlt))

  (defun my-dired-guess-default-hack (orig-func &rest args)
    "Detect subtitles for media player."
    (let* ((rlt (apply orig-func args)))
      (when (and (stringp rlt)
                 (string-match "^mpv .*-quiet" rlt))
        ;; append subtitle to media player cli
        (setq rlt
              (format "%s %s"
                      rlt
                      (or
                       (my-detect-subtitle "English.sub")
                       (my-detect-subtitle "Chinese.sub")
                       (my-detect-subtitle (concat (my-dired-basename) ".sub"))
                       (my-detect-subtitle "English.srt")
                       (my-detect-subtitle "Chinese.srt")
                       (my-detect-subtitle (concat (my-dired-basename) ".srt") t)
                       ""))))
      rlt))
  (advice-add 'dired-guess-default :around #'my-dired-guess-default-hack)

  (defun my-dired-find-file-hack (orig-func &rest args)
    "Avoid accidentally editing huge file in dired."
    (let* ((file (dired-get-file-for-visit)))
      (cond
       ((my-binary-file-p file)
        ;; play media file instead of editing it
        (call-interactively 'dired-do-async-shell-command))

       (t
        (when (and (file-directory-p file)
                   ;; directories like ".." or "." are excluded
                   (not (string-match "\\.\\.\\|/\\.$\\|1080p\\|720p\\|480p" file)))
          (unless (and my-dired-exclude-directory-regexp
                       (string-match my-dired-exclude-directory-regexp file))
            ;; clean up `my-dired-directory-history' before adding new item
            (setq my-dired-directory-history
                  (cl-remove-if-not #'my-file-exists-p my-dired-directory-history))

            ;; add current directory into history
            (unless (or (string-match "/\\.$" file) (member file my-dired-directory-history))
              (push file my-dired-directory-history))))

        (apply orig-func args)))))
  (advice-add 'dired-find-file :around #'my-dired-find-file-hack)

  (defun my-dired-do-async-shell-command-hack (orig-func &rest args)
    "Media player scan dvd-ripped directory in dired correctly."
    (let* ((command (nth 0 args))
           (arg (nth 1 args))
           (file-list (nth 2 args))
           (first-file (file-truename (and file-list (car file-list)))))
      (ignore command)
      (ignore arg)
      (cond
       ;; play dvd directory
       ((file-directory-p first-file)
        (async-shell-command (format "%s -dvd-device %s dvd://1 dvd://2 dvd://3 dvd://4 dvd://1 dvd://5 dvd://6 dvd://7 dvd://8 dvd://9"
                                     (my-guess-media-player-path)
                                     first-file)))
       (t
        (apply orig-func args)))))
  (advice-add 'dired-do-async-shell-command :around #'my-dired-do-async-shell-command-hack)

  (unless my-macos-p
    ;; sort file names (numbered) in dired
    ;; @see https://emacs.stackexchange.com/questions/5649/sort-file-names-numbered-in-dired/5650#5650
    ;; "-1" options breaks dired on mac sometimes
    (setq dired-listing-switches "-laGh1v --group-directories-first"))

  (setq dired-recursive-deletes 'always))

(defun my-computer-sleep-now ()
  "Make my computer sleep now."
  (interactive)
  (let* ((cmd (cond
               (my-cygwin-p
                "rundll32.exe PowrProf.dll,SetSuspendState")
               (my-macos-p
                "pmset sleepnow")
               (t
                "sudo pm-suspend"))))
    (shell-command cmd)))

(defun my-dired-copy-filename-as-kill-hack (&optional arg)
  "Copy file name/path from Dired buffer into clipboard.
If ARG is not nil, copy full path."
  (ignore arg)
  (let ((str (current-kill 0)))
    (my-pclip str)
    (message "%s => clipboard" str)))
(advice-add 'dired-copy-filename-as-kill :after #'my-dired-copy-filename-as-kill-hack)

(defun my-media-player-opts-setup ()
  "Set up `my-media-player-extra-opts'."
  (interactive)
  (let* ((opts '(("Clockwise 90 degree rotation" . "-vf rotate=1")
                 ("Anticlockwise 90 degree rotation" . "-vf rotate=2")))
         (selected (completing-read "Media Player setup: " opts)))
    (unless (string-empty-p selected)
      (setq selected (cdr (assoc selected opts)))
      (kill-new selected)
      (message "\"%s\" => kill-ring" selected))))

;; {{ dired

(with-eval-after-load 'dired
  (defun my-replace-dired-base (base)
    "Change file name in `wdired-mode'"
    (let* ((fp (dired-file-name-at-point))
           (fb (file-name-nondirectory fp))
           (ext (file-name-extension fp))
           (dir (file-name-directory fp))
           (nf (concat base "." ext)))
      (when (yes-or-no-p (format "%s => %s at %s?"
                                 fb nf dir))
        (rename-file fp (concat dir nf)))))
  (defun my-extract-mp3-from-video ()
    "Extract mp3 from current video file using ffmpeg."
    (interactive)
    (let* ((video-file (file-name-nondirectory (dired-file-name-at-point)))
           (params (split-string (string-trim (read-string "Please input start-second [total seconds] (e.g, \"6 10\" or \"05:30 5\") or just press enter: "))
                                 " +"))
           (start (car params))
           (total (if (eq (length params) 1) "5" (nth 1 params)))
           cmd)
      (cond
       ((string= start "")
        ;; extract audio to MP3 with sample rate 44.1Khz (CD quality), stereo, and 2 channels
        (setq cmd (format "ffmpeg -i \"%s\" -vn -ar 44100 -ac 2 -ab 192 -f mp3 \"%s\""
                          video-file
                          (concat (file-name-base video-file) ".mp3"))))
       (t
        (setq cmd (format "ffmpeg -i \"%s\" -vn -ss %s -t %s -acodec copy \"%s\""
                          video-file
                          start
                          total
                          (format "%s-%s-%s.mp3" (file-name-base video-file) start total)))))
      (shell-command (concat cmd " &"))))

  (defun my-extract-mkv-subtitle (&optional lang-p)
    "Use mkvtoolnix to extract mkv subtitle with LANG-P."
    (interactive "P")
    (let* ((file (file-name-nondirectory (dired-file-name-at-point)))
           (ext (file-name-extension file))
           (default-directory (file-name-directory (dired-file-name-at-point)))
           (lang "eng")
           trunks
           track-number)
      (cond
       ((not (string= "mkv" ext))
        (message "Only mkv files can be processed."))
       ((not (executable-find "mkvextract"))
        (message "Please install mkvtoolnix."))
       (t
        ;; split output into trunks
        (setq trunks (split-string (shell-command-to-string (format "mkvinfo \"%s\"" file))
                                   "| ?\\+ [A-Z][^\n]+[\n]*"))
        ;; only interested english subtitle trunk
        (setq trunks (cl-remove-if-not
                      (lambda (trunk)
                        (string-match "Track type: subtitles" trunk))
                      trunks))
        ;; If there is more than one subtitle, process English track only
        (when (> (length trunks) 1)
          (when lang-p
            (setq lang (read-string "Please input language code (eng, spa ...): ")))
          (setq trunks (cl-remove-if-not
                        (lambda (trunk)
                          (string-match (concat "Language: " lang) trunk))
                        trunks)))
        (when (and (> (length trunks) 0)
                   (string-match "Track number: \\([0-9]+\\)" (car trunks)))

          ;; only extract the track number from the first truck
          (setq track-number (1- (string-to-number (match-string 1 (car trunks)))))
          (shell-command (format "mkvextract tracks \"%s\" %s:\"%s.srt\" > /dev/null 2>&1"
                                 file
                                 track-number
                                 (file-name-base file))))))))

  (defun my-record-wav-by-mp3 ()
    "Record a wav using meta data from current mp3 file."
    (interactive)
    (let* ((mp3-file (file-name-nondirectory (dired-file-name-at-point)))
           (base (file-name-base mp3-file))
           (params (split-string base  "-"))
           (output-file (concat base ".wav"))
           (total (string-to-number (nth (1- (length params)) params)))
           cmd)
      (if (= total 0) (setq total 4))
      (setq cmd (format "arecord -fdat -d %s \"%s\""
                        total
                        output-file))
      (message "Start recording %s seconds wav ..." total)
      (my-async-shell-command cmd)))
  (defun my-play-both-mp3-and-wav ()
    "Play wav and mp3."
    (interactive)
    (let* ((audio-file (file-name-nondirectory (dired-file-name-at-point)))
           (base (file-name-base audio-file))
           (ext (file-name-extension audio-file) )
           (cmd (format "mpv -quiet \"%s\" \"%s\""
                        audio-file
                        (concat base "." (if (string= ext "mp3") "wav" "mp3")))))
      (my-async-shell-command cmd)))
  (defun my-copy-file-info (fn)
    "Copy file or directory info."
    (let* ((file-name (dired-file-name-at-point)))
      (when (file-directory-p file-name)
        (setq file-name (directory-file-name file-name)))
      (message "%s => clipboard & yank ring"
               (my-copy-yank-str (funcall fn file-name)))))
  (defhydra my-hydra-dired (:color blue)
    "
^Misc^                      ^File^              ^Copy Info^
-----------------------------------------------------------------
[_vv_] Video => Mp3        [_R_] Move           [_pp_] Path
[_aa_] Record by mp3       [_cf_] New           [_nn_] Name
[_zz_] Play wav&mp3        [_rr_] Edit names    [_bb_] Base name
[_sa_] Fetch subtitle(s)   [_C_]  Copy          [_dd_] directory
[_se_] Extract subtitle    [_rb_] Change base
[_ee_] Mkv => Srt          [_df_] Diff 2 files
[_+_] Create directory     [_ff_] Find
[_mp_] Media Player opts   [_du_] File usage
"
    ("mp" my-media-player-opts-setup)
    ("sa" shenshou-download-subtitle)
    ("se" shenshou-extract-subtitle-from-zip)
    ("pp" (my-copy-file-info 'file-truename))
    ("nn" (my-copy-file-info 'file-name-nondirectory))
    ("bb" (my-copy-file-info 'file-name-base))
    ("dd" (my-copy-file-info 'file-name-directory))
    ("rb" (my-replace-dired-base (car kill-ring)))
    ("vv" my-extract-mp3-from-video)
    ("ee" my-extract-mkv-subtitle)
    ("aa" my-record-wav-by-mp3)
    ("zz" my-play-both-mp3-and-wav)
    ("C" dired-do-copy)
    ("R" dired-do-rename)
    ("cf" find-file)
    ("du" my-file-usage)
    ("df" my-ediff-files)
    ("rr" dired-toggle-read-only)
    ("ff" (lambda (regexp)
            (interactive "sMatching regexp: ")
            (find-lisp-find-dired default-directory regexp)))
    ("+" dired-create-directory)
    ("q" nil)))

(defun dired-mode-hook-hydra-setup ()
  "Set up hydra for `dired-mode'."
  (local-set-key (kbd "y") 'my-hydra-dired/body))
(add-hook 'dired-mode-hook 'dired-mode-hook-hydra-setup)
;; }}

(my-comma-leader-def
  "dj" 'dired-jump)

(provide 'init-dired)
;;; init-dired.el ends here
