;;; init-subtitles.el --- Subtitles configuration  -*- lexical-binding: t -*-

;;; Code:

(autoload 'srt-renumber-subtitles "subtitles" "" t)
(autoload 'srt-offset-subtitles "subtitles" "" t)
(autoload 'srt-mult-subtitles "subtitles" "" t)
(autoload 'srt-convert-sub-to-srt "subtitles" "" t)
(autoload 'srt-slow-down "subtitles" "" t)
(autoload 'srt-speed-up "subtitles" "" t)

(defun my-srt-play-video-at-point ()
  "In srt file, play video from current time stamp.
Emacs 27 is required."
  (interactive)
  (my-ensure 'mybigword)
  (my-ensure 'find-lisp)
  (let* ((str (thing-at-point 'paragraph))
         (regexp  "^\\([0-9]+:[0-9]+:[0-9]+\\),[0-9]+ +-->")
         (start-time (and (string-match regexp str)
                          (match-string 1 str)))
         (videos (find-lisp-find-files-internal
                  "."
                  (lambda (file dir)
                    (and (not (file-directory-p (expand-file-name file dir)))
                         (member (file-name-extension file)
                                 my-media-file-extensions)))
                  (lambda (dir parent)
                    (ignore parent)
                    (not (member dir '("." ".." ".git" "sub" "Sub"))))))
         (srt-base-name (file-name-base buffer-file-name)))

    (when srt-base-name
      (setq videos (sort videos `(lambda (a b) (< (string-distance a ,srt-base-name)
                                                  (string-distance b ,srt-base-name))))))
    (when (and (> (length videos) 0) start-time)
      ;; plays the matched video
      (mybigword-run-mplayer start-time (car videos)))))

(defun my-srt-offset-subtitles-from-point (seconds)
  "Offset subtitles from point by SECONDS (float, e.g. -2.74).
Continue the video with updated subtitle."
  (interactive "NSeconds to offset (float e.g. -2.74): ")
  (my-ensure 'subtitles)
  (save-excursion
    (save-restriction
      (goto-char (car (bounds-of-thing-at-point 'paragraph)))
      (narrow-to-region (point) (point-max))
      (srt-offset-subtitles seconds)))
  (save-buffer)
  (my-srt-play-video-at-point))

(provide 'init-subtitles)
;;; init-subtitles.el ends here
