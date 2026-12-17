;;; meow-pinyin-test.el --- Meow find and till regressions -*- lexical-binding: t; -*-

(require 'ert)
(require 'init-meow-pinyin)

(defmacro meow-pinyin-test-with-buffer (text &rest body)
  (declare (indent 1))
  `(save-window-excursion
     (with-temp-buffer
       ;; Meow limits number overlays to the selected window.
       (switch-to-buffer (current-buffer))
       (insert ,text)
       (goto-char (point-min))
       (let ((meow-normal-mode t)
             (transient-mark-mode t)
             (meow-use-cursor-position-hack nil)
             meow--last-find meow--last-till meow--expand-nav-function
             meow--expand-overlays meow--beacon-overlays meow--highlight-timer)
         (unwind-protect (progn ,@body)
           (when meow--highlight-timer (cancel-timer meow--highlight-timer)))))))

(ert-deftest meow-pinyin-find-and-expand ()
  (meow-pinyin-test-with-buffer "我爱中国，也爱中文。"
    (use-local-map (make-sparse-keymap))
    (local-set-key "f" #'meow-find)
    (local-set-key "1" #'meow-expand-1)
    (execute-kbd-macro "fz")
    (should (equal meow--selection '((select . find) 1 4)))
    (should (equal (mapcar #'overlay-start meow--expand-overlays) '(9)))
    (execute-kbd-macro "1")
    (should (equal (buffer-substring (mark) (point)) "我爱中国，也爱中"))))

(ert-deftest meow-pinyin-till-and-expand ()
  (meow-pinyin-test-with-buffer "我爱中国，也爱中文。"
    (let ((meow-use-cursor-position-hack t))
      (meow-till 1 ?z)
      (should (equal meow--selection '((select . till) 1 3)))
      (should (equal (mapcar #'overlay-start meow--expand-overlays) '(7)))
      (meow-expand-1)
      (should (equal (buffer-substring (mark) (point)) "我爱中国，也爱")))))

(ert-deftest meow-pinyin-backwards-and-counts ()
  (dolist (command '(meow-find meow-till))
    (meow-pinyin-test-with-buffer "我爱中国，也爱中文。"
      (let ((find (eq command 'meow-find)))
        (funcall command 2 ?z)
        (should (= (point) (if find 9 8)))
        (goto-char (point-max))
        (funcall command -1 ?z)
        (should (= (point) (if find 8 9)))
        (meow-expand-1)
        (should (= (mark) (point-max)))
        (should (= (point) (if find 3 4)))
        (goto-char (point-max))
        (funcall command -2 ?z)
        (should (= (point) (if find 3 4)))))))

(ert-deftest meow-pinyin-punctuation-and-expand-anchor ()
  (meow-pinyin-test-with-buffer "我爱中国，也爱中文。"
    (meow-find 1 ?,)
    (should (= (point) 6))
    (meow-till-expand 1 ?.)
    (should (equal (buffer-substring (mark) (point)) "我爱中国，也爱中文"))))

(ert-deftest meow-pinyin-literal-case-and-miss ()
  (meow-pinyin-test-with-buffer "Zz中["
    (meow-find 1 ?z)
    (should (= (point) 3))
    (meow-till 1 ?Z)
    (should (= (point) 3))
    (meow-expand-1)
    (should (= (point) 4))
    (meow-find 1 ?\[)
    (should (= (point) 5))))

(ert-deftest meow-pinyin-till-stops-at-last-match ()
  (meow-pinyin-test-with-buffer "甲中乙"
    (meow-till 1 ?z)
    (meow-expand-1)
    (should (equal (buffer-substring (mark) (point)) "甲"))
    (goto-char (point-max))
    (meow-till 1 ?z)
    (should (eobp))))

(ert-deftest meow-pinyin-return ()
  (meow-pinyin-test-with-buffer "a\nb\nc"
    (meow-find 1 ?\r)
    (should (= (point) 3))
    (meow-expand-1)
    (should (= (point) 5))
    (meow-till -1 ?\r)
    (should (= (point) 3))))

(ert-deftest meow-pinyin-beacons ()
  (dolist (command '(meow-find meow-till))
    (meow-pinyin-test-with-buffer "我爱中国，也爱中文。再"
      (let ((mouse-secondary-overlay (make-overlay 1 11)))
        (funcall command 1 ?z)
        (meow--beacon-update-overlays)
        (should (equal (mapcar #'overlay-start meow--beacon-overlays)
                       (if (eq command 'meow-find) '(9) '(8))))))))

(ert-deftest meow-pinyin-beacon-respects-secondary-edges ()
  ;; The secondary selection is [3,8). Both ends match z.
  (dolist (case '((meow-till -1 nil 6 "XX中甲中中YY")
                  (meow-till 1 t 4 "XX中甲中中YY")
                  (meow-find 1 nil 4 "XX中中乙中YY")))
    (pcase-let ((`(,command ,direction ,hack ,start ,expected) case))
      (meow-pinyin-test-with-buffer "XX中甲中乙中YY"
        (let ((mouse-secondary-overlay (make-overlay 3 8))
              (meow-use-cursor-position-hack hack))
          (goto-char start)
          (funcall command direction ?z)
          (meow--beacon-update-overlays)
          (meow--beacon-apply-command #'delete-char)
          (should (equal (buffer-string) expected)))))))

;;; meow-pinyin-test.el ends here
