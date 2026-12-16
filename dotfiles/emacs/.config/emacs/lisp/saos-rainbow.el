;;; saos-rainbow.el --- Regenbogen-Klammern in Gelb/Grün -*- lexical-binding: t -*-
;; Kein Paket. ( [ { und ) ] } bekommen je Verschachtelungstiefe eine eigene Farbe:
;; Gelb- und Grüntönen im Wechsel (Saos, 15.12.: besser sichtbar als der SAOS-Verlauf).
;; Klammern in Strings/Kommentaren bleiben normal. Schließende Klammer ohne
;; Gegenstück: rot unterstrichen.
;; Tiefe kommt aus syntax-ppss (Emacs' eigener Klammer-Parser, gecacht -> schnell).

(defvar saos-rainbow-farben ["#ffd866" "#55ff88" "#d4f53c" "#3fe0b0"]
  "Farben je Tiefe: gelb, grün, zitronengelb, mint (wechseln ab, damit Nachbarn klar trennbar).")

(defvar saos-rainbow--faces
  (vconcat (seq-map-indexed
            (lambda (farbe i)
              (let ((face (intern (format "saos-rainbow-%d" i))))
                (custom-declare-face face `((t :foreground ,farbe :weight bold))
                                     (format "Klammer-Tiefe %d." i) :group 'faces)
                face))
            saos-rainbow-farben)))

(defface saos-rainbow-fehler
  '((t :foreground "#ff3c50" :weight bold :underline (:style wave :color "#ff3c50")))
  "Schließende Klammer ohne passende öffnende.")

(defun saos-rainbow--treffer (grenze)
  "Font-lock-Matcher: nächste echte Klammer bis GRENZE einfärben."
  (let (gefunden)
    (while (and (not gefunden) (re-search-forward "[][(){}]" grenze t))
      (let* ((pos (match-beginning 0))
             (ppss (save-excursion (syntax-ppss pos))))
        (unless (or (nth 3 ppss) (nth 4 ppss)          ; in String/Kommentar
                    (not (memq (char-syntax (char-after pos)) '(?\( ?\)))))
          (let* ((tiefe (car ppss))
                 (zu (eq (char-syntax (char-after pos)) ?\)))
                 (face (cond ((and zu (<= tiefe 0)) 'saos-rainbow-fehler)
                             (t (aref saos-rainbow--faces
                                      (mod (if zu (1- tiefe) tiefe)
                                           (length saos-rainbow--faces)))))))
            (put-text-property pos (1+ pos) 'face face)
            (setq gefunden t)))))
    gefunden))

(defconst saos-rainbow--keywords '((saos-rainbow--treffer)))

(define-minor-mode saos-rainbow-mode
  "Regenbogen-Klammern im SAOS-Verlauf."
  :lighter nil
  (font-lock-remove-keywords nil saos-rainbow--keywords)
  (when saos-rainbow-mode
    ;; 'append: nach der normalen Hervorhebung, damit die Klammerfarbe gewinnt
    (font-lock-add-keywords nil saos-rainbow--keywords 'append))
  (font-lock-flush))

(add-hook 'prog-mode-hook #'saos-rainbow-mode)

(provide 'saos-rainbow)
;;; saos-rainbow.el ends here
