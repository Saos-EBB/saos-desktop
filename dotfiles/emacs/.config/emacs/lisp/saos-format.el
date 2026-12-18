;;; saos-format.el --- Formatieren: beim Speichern + Strg+Shift+L -*- lexical-binding: t -*-
;; Kein Paket: Puffer geht per stdin an den Formatter, Ergebnis ersetzt den Text
;; (replace-buffer-contents -> Cursor und Markierungen bleiben stehen).
;; Formatter-Fehler (z. B. Syntaxfehler) ändern nichts, nur eine Meldung unten.
;; Projekt ohne Formatieren beim Speichern: .dir-locals.el -> ((nil . ((saos-format-beim-speichern . nil))))

(defvar saos-format-programme
  '(((typescript-ts-mode tsx-ts-mode js-ts-mode js-mode
      json-ts-mode js-json-mode html-ts-mode mhtml-mode css-ts-mode css-mode)
     "prettier" "--stdin-filepath" DATEI)
    ((c-ts-mode c++-ts-mode c-mode c++-mode) "clang-format" "--assume-filename=" DATEI)
    ((java-ts-mode java-mode) "google-java-format" "-")
    ((python-ts-mode python-mode) "ruff" "format" "--stdin-filename" DATEI "-")
    ((csharp-ts-mode csharp-mode) "csharpier" "format" "--stdin-path" DATEI)
    ((bash-ts-mode sh-mode) "shfmt" "-i" "2" "-ci" "-filename" DATEI "-")
    ((sql-mode) "sql-formatter" "--language" "postgresql"))
  "Je Eintrag: (MODI PROGRAMM ARG...). DATEI wird durch den Dateinamen ersetzt.
Ein String direkt vor DATEI, der auf = endet, wird mit dem Dateinamen verbunden.")

(defvar-local saos-format-beim-speichern t "Nil = beim Speichern nicht formatieren.")
(put 'saos-format-beim-speichern 'safe-local-variable #'booleanp)

(defun saos-format--befehl ()
  "Befehlszeile für den aktuellen Modus, oder nil."
  (let ((eintrag (seq-find (lambda (e) (apply #'derived-mode-p (car e))) saos-format-programme))
        (datei (or buffer-file-name (buffer-name)))
        (ergebnis nil))
    (when eintrag
      (dolist (arg (cdr eintrag))
        (cond ((not (eq arg 'DATEI)) (push arg ergebnis))
              ((and ergebnis (string-suffix-p "=" (car ergebnis)))
               (setcar ergebnis (concat (car ergebnis) datei)))
              (t (push datei ergebnis))))
      (nreverse ergebnis))))

(defun saos-format ()
  "Aktuelle Datei mit dem passenden Formatter formatieren."
  (interactive)
  (let ((befehl (saos-format--befehl)))
    (cond
     ((not befehl) (when (called-interactively-p 'any)
                     (message "Kein Formatter für %s" major-mode)))
     ((not (executable-find (car befehl)))
      (message "Formatter fehlt: %s" (car befehl)))
     (t
      (let ((aus (generate-new-buffer " *saos-format*"))
            (fehler (make-temp-file "saos-format"))
            (coding-system-for-read 'utf-8)
            (coding-system-for-write 'utf-8))
        (unwind-protect
            (let ((rc (apply #'call-process-region (point-min) (point-max) (car befehl)
                             nil (list aus fehler) nil (cdr befehl))))
              (if (zerop rc)
                  (unless (= (compare-buffer-substrings nil nil nil aus nil nil) 0)
                    (replace-buffer-contents aus 3))
                (message "%s: %s" (car befehl)
                         (with-temp-buffer
                           (insert-file-contents fehler)
                           (string-trim (buffer-substring (point-min) (line-end-position 3)))))))
          (kill-buffer aus)
          (delete-file fehler)))))))

(defun saos-format--vor-speichern ()
  (when saos-format-beim-speichern (saos-format)))
(add-hook 'before-save-hook #'saos-format--vor-speichern)

(provide 'saos-format)
;;; saos-format.el ends here
