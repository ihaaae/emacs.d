;;; init-emms.el --- multimedia setup  -*- lexical-binding: t -*-

;;; Commentary:

;;; Code:

(require-package 'emms)

(defun my-emms-track-description (track)
  "Description of TRACK."
  (let ((desc (emms-track-simple-description track))
        (type (emms-track-type track)))
    (when (eq 'file type)
      (setq desc (my-strip-path desc 2)))
    desc))

(with-eval-after-load 'emms
  ;; minimum setup is more robust
  (emms-minimalistic)

  (setq emms-track-description-function 'my-emms-track-description)

  ;; Extract track's information
  ;; @see https://www.gnu.org/software/emms/manual/#Track-Information
  ;; But more methods slows down emms
  ;; On Debian:
  ;;   run "sudo apt install emms" to install emms-print-metadata
  ;;   run "sudo apt install libimage-exiftool-perl" to install exiftool
  (let* ((emms-cli-p (executable-find "emms-print-metadata"))
         (exiftool-p (executable-find "exiftool")))
    (cond
     (emms-cli-p
      (require 'emms-info-libtag)
      (setq emms-info-functions '(emms-info-libtag)))

     (exiftool-p
      (require 'emms-info-exiftool)
      (setq emms-info-functions '(emms-info-exiftool))))

    (when (or emms-cli-p exiftool-p)
      (setq emms-track-initialize-functions '(emms-info-initialize-track))))

  (setq emms-player-list '(emms-player-mpv)))

(defun my-emms-play (&optional subdir-p)
  "Play media files which are marked or in marked sub-directories.
If SUBDIR-P is t, play videos in sub-directories too."
  (interactive "P")
  (my-ensure 'emms)
  (my-ensure 'emms-player-simple)

  (unless (eq major-mode 'dired-mode)
    (error "This command is only used in `dired-mode'"))

  ;; full screen
  (unless (member "-fs" emms-player-mpv-parameters)
    (push "-fs" emms-player-mpv-parameters))

  (let* ((emms-track-description-function #'emms-track-simple-description)
         (items (dired-get-marked-files))
         (regexp (my-file-extensions-to-regexp my-media-file-extensions))
         (dir default-directory)
         found)

    ;; Clear old playlist and force its default-directory
    ;; to the current Dired directory.
    (let ((playlist-buffer
           (get-buffer-create emms-playlist-buffer-name)))
      (with-current-buffer playlist-buffer
        (emms-playlist-mode)
        (setq default-directory dir)
        (emms-playlist-current-clear)))

    (cond
     ;; at least two items are selected
     ((> (length items) 1)
      (dolist (item items)
        (cond
         ((file-directory-p item)
          (emms-add-directory-tree item)
          (setq found t))

         ((string-match regexp item)
          ;; add media file to the playlist
          (emms-add-file item)
          (setq found t))))

      (when found
        (with-current-buffer emms-playlist-buffer-name
          (emms-playlist-current-select-first)
          (emms-start))))

     (subdir-p
      (emms-add-directory-tree default-directory)
      (with-current-buffer emms-playlist-buffer-name
        (emms-playlist-current-select-first)
        (emms-start)))

     ;; play video under current directory and default directory
     (t
      (emms-play-directory default-directory)))))

(defvar my-emms-playlist-random-track-keyword "mozart"
  "Keyword to find next random track in emms playlist.
Space in the keyword matches any characters.
 \"|\" means OR operator in regexp.")

(defvar my-emms-playlist-filter-keyword "mozart"
  "Keyword to filter tracks in emms playlist.
Space in the keyword matches any characters.
 \"|\" means OR operator in regexp.")

(defvar my-emms-track-regexp-function
  (lambda (str)
    ;; can search track with Chinese information
    (my-emms-track-regexp-internal (my-extended-regexp str)))
  "Get regexp to search track.")

(defun my-emms-track-regexp-internal (keyword)
  "Convert KEYWORD into regexp for matching tracks."
  (let* ((re (replace-regexp-in-string "|" "\\\\|" keyword)))
    (setq re (replace-regexp-in-string " +" ".*" re))))

(defun my-emms-track-match-p (track keyword)
  "Test if TRACK's information match KEYWORD."
  (let* ((case-fold-search t)
         (regexp (funcall my-emms-track-regexp-function keyword))
         s)
    (or (string-match regexp (emms-track-force-description track))
        (and (setq s (emms-track-get track 'info-genre)) (string-match regexp s))
        (and (setq s (emms-track-get track 'info-title)) (string-match regexp s))
        (and (setq s (emms-track-get track 'info-album)) (string-match regexp s))
        (and (setq s (emms-track-get track 'info-composer)) (string-match regexp s))
        (and (setq s (emms-track-get track 'info-artist)) (string-match regexp s)))))

(defun my-emms-show ()
  "Show information of current track."
  (interactive)
  (let* ((emms-track-description-function (lambda (track)
                                            (let ((composer (emms-track-get track 'info-composer))
                                                  (artist (emms-track-get track 'info-artist)))
                                              (concat (if composer (format "%s(C) => " composer))
                                                      (if artist (format "%s(A) => " artist))
                                                      (my-emms-track-description track))))))
    (emms-show)))

(defun my-emms-search-track ()
  "Search track."
  (let* ((case-fold-search t)
         (continue-p t)
         found-p
         track)
    (while continue-p
      (cond
       ((and (setq track (emms-playlist-track-at))
             (my-emms-track-match-p track my-emms-playlist-random-track-keyword))
        (emms-playlist-mode-play-current-track)
        (setq found-p t)
        (setq continue-p nil))
       (t
        (forward-line 1)
        (setq continue-p (< (point) (1- (point-max)))))))

    found-p))

(defun my-emms-playlist-random-track (&optional input-p)
  "Play random track in emms playlist.
If INPUT-P is t, `my-emms-playlist-random-track-keyword' is input by user."
  (interactive "P")
  (when input-p
    (setq my-emms-playlist-random-track-keyword
          (read-string "Keyword for random track: ")))

  (with-current-buffer emms-playlist-buffer-name
    ;; search below current track
    (forward-line 1)
    (let* ((found-p (my-emms-search-track)))
      ;; if not found, search from the beginning
      (unless found-p
        (goto-char (point-min))
        (setq found-p (my-emms-search-track)))
      (cond
       (found-p
        ;; show current track info
        (my-emms-show))
       (t
        (message "No track is found."))))))

(defun my-emms-playlist-filter (&optional input-p)
  "Filter tracks in emms playlist.
If INPUT-P is t, `my-emms-playlist-random-track-keyword' is input by user."
  (interactive "P")
  ;; shuffle the playlist
  (when input-p
    (setq my-emms-playlist-filter-keyword
          (read-string "Keyword to filter tracks in playlist: ")))
  (with-current-buffer emms-playlist-buffer-name
    (goto-char (point-min))
    (let* ((case-fold-search t)
           track)
      (while (setq track (emms-playlist-track-at))
        (cond
         ((my-emms-track-match-p track my-emms-playlist-filter-keyword)
          (forward-line 1))
         (t
          (emms-playlist-mode-kill-track))))))
  (emms-random)
  ;; show current track info
  (my-emms-show))

(defvar my-music-root-directory "~/Dropbox/music"
  "Music root directory.")

(defun my-music (&optional no-shuffle-p)
  "My music.  If NO-SHUFFLE-P is t, don't shuffle the tracks."
  (interactive "P")
  (my-ensure 'emms)
  (my-ensure 'emms-player-simple)

  (emms-stop)
  (when (get-buffer emms-playlist-buffer-name)
    (kill-buffer emms-playlist-buffer-name))

  (let ((m3u-files (my-lisp-find-file-or-directory my-music-root-directory ".*\\.m3u"))
        ;; emms might regards bsd find as gnu find
        (emms-source-file-directory-tree-function (if my-linux-p 'emms-source-file-directory-tree-find
                                                    'emms-source-file-directory-tree-internal)))
    (cond
     ((car m3u-files)
      (emms-play-playlist (car m3u-files)))
     (t
      (emms-play-directory-tree my-music-root-directory))))

  (unless no-shuffle-p
    (emms-shuffle))
  (emms-next))

;; {{ music
(defun mpc-which-song ()
  "Copy mpc song's name."
  (interactive)
  (let* ((msg (car (my-nonempty-lines (shell-command-to-string "mpc")))))
    (message msg)
    (my-copy-yank-str msg)))

(defun mpc-next-prev-song (&optional previous)
  "Select PREVIOUS song if it's not nil; or else select next song."
  (interactive)
  (message (car (my-nonempty-lines (shell-command-to-string
                                    (concat "mpc "
                                            (if previous "prev" "next")))))))
;; }}

(defun my-extended-regexp (str)
  "Build regex compatible with pinyin from STR."
  (let* ((len (length str))
         bn)
    (cond
     ;; do nothing
     ((<= (length str) 1))

     ;; If the first character of input is ":" or ";",
     ;; remaining input is converted into Chinese pinyin regex.
     ((or (and (string-match "[:\|;]" (substring str 0 1))
               (setq str (substring str 1 len)))
          ;; If current buffer matches certain pattern
          (and (setq bn (buffer-name))
               (or (member bn '("*Org Agenda*"))
                   (string-match ".*EMMS Playlist\\|\\.org$" bn))))
      (my-ensure 'pinyinlib)
      (setq str (pinyinlib-build-regexp-string str)))

     ;; If the first character of input is "/",
     ;; remaining input is converted to pattern to search camel case word
     ;; For example, input "/ic" match "isController" or "isCollapsed"
     ((string= (substring str 0 1) "/")
      (let* ((rlt "")
             (i 0)
             (subs (substring str 1 len))
             c)
        (when (> len 2)
          (setq subs (upcase subs))
          (while (< i (length subs))
            (setq c (elt subs i))
            (setq rlt (concat rlt (cond
                                   ((not (or (and (>= c ?a) (<= c ?z))
                                             (and (>= c ?A) (<= c ?Z))))
                                    (format "%c" c))
                                   (t
                                    (concat (if (= i 0) (format "[%c%c]" (+ c 32) c)
                                              (format "%c" c))
                                            "[a-z]+")))))
            (setq i (1+ i))))
        (setq str rlt))))
    str))

(defun my-lisp-find-file-or-directory (root regexp &optional prefer-directory-p)
  "Find files or directories in ROOT whose names match REGEXP.
If PREFER-DIRECTORY-P is t, return directory; or else, returns file.
This function is written in pure Lisp and slow."
  (my-ensure 'find-lisp)
  (find-lisp-find-files-internal
   root
   (lambda (file dir)
     (let* ((directory-p (file-directory-p (expand-file-name file dir)))
            (rlt (and (if prefer-directory-p directory-p (not directory-p))
                      (not (or (string= file ".") (string= file "..")))
                      (string-match regexp file))))
       rlt))
   'find-lisp-default-directory-predicate))

(add-to-list 'my-linum-inhibit-modes 'emms-playlist-mode)

(defconst my-emms-launcher-heads
  '(("R" (progn (emms-shuffle) (emms-random)) "Random" :column "Emms")
    ("n" emms-next "Next")
    ("p" emms-previous "Previous")
    ("P" emms-pause "Pause")
    ("S" emms-stop "Stop")
    ("O" emms-play-playlist "Open")
    ("L" emms-playlist-mode-go "Playlist")
    ("K" my-emms-playlist-random-track "Search")
    ("F" my-emms-playlist-filter "Filter")
    ("E" (emms-seek-to 0) "Replay")))

(provide 'init-emms)
;;; init-emms.el ends here
