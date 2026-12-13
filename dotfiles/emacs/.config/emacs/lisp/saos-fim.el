;;; saos-fim.el --- Autocomplete mit lokalem Qwen2.5-Coder (llama-server /infill) -*- lexical-binding: t -*-
;; C-' : Server starten (systemd-User-Dienst llama-fim) und Autocomplete einschalten;
;;       nochmal: ausschalten und Server stoppen.
;; Vorschlag erscheint grau hinter dem Cursor, TAB übernimmt ihn, jede andere Eingabe verwirft ihn.
;; Nur eingebaute Mittel (url, json, Overlays), kein externes Paket.

(require 'url)

(defvar saos-fim-mode)   ; definiert weiter unten (define-minor-mode)

(defgroup saos-fim nil "Lokales FIM-Autocomplete." :group 'tools)
(defcustom saos-fim-url "http://127.0.0.1:8012/infill" "llama-server /infill-Adresse." :type 'string)
(defcustom saos-fim-pause 0.35 "Sekunden ohne Tippen bis zur Anfrage." :type 'number)
(defcustom saos-fim-vorher 3000 "Zeichen vor dem Cursor als Kontext." :type 'integer)
(defcustom saos-fim-nachher 1000 "Zeichen nach dem Cursor als Kontext." :type 'integer)
(defcustom saos-fim-laenge 64 "Höchstens so viele Tokens vorschlagen." :type 'integer)

(defface saos-fim-vorschlag '((t :foreground "#8a8a94" :slant italic))
  "Grauer Vorschlagstext (Token text-muted).")

(defvar saos-fim--timer nil)
(defvar-local saos-fim--overlay nil)
(defvar-local saos-fim--text nil)
(defvar-local saos-fim--anfrage 0 "Zähler: nur die Antwort auf die letzte Anfrage zählt.")

(defun saos-fim--weg ()
  "Vorschlag entfernen."
  (when saos-fim--overlay (delete-overlay saos-fim--overlay))
  (setq saos-fim--overlay nil saos-fim--text nil))

(defun saos-fim--zeigen (text pos)
  (saos-fim--weg)
  (when (and (> (length text) 0) (= (point) pos))
    (setq saos-fim--text text
          saos-fim--overlay (make-overlay pos pos nil t nil))
    ;; Cursor bleibt vor dem grauen Text
    (let ((s (propertize text 'face 'saos-fim-vorschlag)))
      (put-text-property 0 1 'cursor t s)
      (overlay-put saos-fim--overlay 'after-string s))))

(defun saos-fim--fragen ()
  "Anfrage an llama-server für den aktuellen Puffer, Antwort asynchron."
  (when (and saos-fim-mode (not (minibufferp)) (not buffer-read-only) (not (region-active-p)))
    (let* ((puffer (current-buffer))
           (pos (point))
           (nr (setq saos-fim--anfrage (1+ saos-fim--anfrage)))
           (url-request-method "POST")
           (url-request-extra-headers '(("Content-Type" . "application/json")))
           (url-request-data
            (encode-coding-string
             (json-serialize
              `((input_prefix . ,(buffer-substring-no-properties (max (point-min) (- pos saos-fim-vorher)) pos))
                (input_suffix . ,(buffer-substring-no-properties pos (min (point-max) (+ pos saos-fim-nachher))))
                (n_predict . ,saos-fim-laenge)
                (temperature . 0)
                (cache_prompt . t)
                (stop . ["\n\n"])))
             'utf-8)))
      (ignore-errors
        (url-retrieve
         saos-fim-url
         (lambda (status)
           (let ((antwort (unless (plist-get status :error)
                            (goto-char (point-min))
                            (when (re-search-forward "\n\n" nil t)
                              (ignore-errors
                                (gethash "content" (json-parse-buffer)))))))
             (kill-buffer (current-buffer))
             (when (and (stringp antwort) (buffer-live-p puffer))
               (with-current-buffer puffer
                 (when (and (= nr saos-fim--anfrage) (= (point) pos)
                            (eq (window-buffer (selected-window)) puffer))
                   (saos-fim--zeigen (string-trim-right antwort) pos))))))
         nil t t)))))

(defun saos-fim--nach-befehl ()
  "Nach jedem Befehl: alten Vorschlag weg, nach kurzer Pause neu fragen."
  (unless (eq this-command 'saos-fim-annehmen)
    (saos-fim--weg))
  (when saos-fim--timer (cancel-timer saos-fim--timer))
  (when (memq this-command '(self-insert-command newline delete-backward-char
                             backward-delete-char-untabify indent-for-tab-command))
    (setq saos-fim--timer (run-with-idle-timer saos-fim-pause nil
                                               (lambda (b) (when (buffer-live-p b)
                                                             (with-current-buffer b (saos-fim--fragen))))
                                               (current-buffer)))))

(defun saos-fim-annehmen ()
  "Vorschlag übernehmen; ohne Vorschlag macht TAB, was es sonst tut."
  (interactive)
  (if saos-fim--text
      (let ((text saos-fim--text))
        (saos-fim--weg)
        (insert text))
    (call-interactively #'indent-for-tab-command)))

(defvar-keymap saos-fim-mode-map
  "TAB" (list 'menu-item "" #'saos-fim-annehmen :filter (lambda (cmd) (and saos-fim--text cmd))))

(define-minor-mode saos-fim-mode
  "Lokales FIM-Autocomplete (Qwen2.5-Coder über llama-server)."
  :lighter " FIM"
  (if saos-fim-mode
      (add-hook 'post-command-hook #'saos-fim--nach-befehl nil t)
    (remove-hook 'post-command-hook #'saos-fim--nach-befehl t)
    (saos-fim--weg)))

(define-globalized-minor-mode saos-fim-global-mode saos-fim-mode
  (lambda () (when (derived-mode-p 'prog-mode 'text-mode) (saos-fim-mode 1))))

(defun saos-fim-umschalten ()
  "C-': Server starten + Autocomplete an, bzw. aus + Server stoppen."
  (interactive)
  (if saos-fim-global-mode
      (progn
        (saos-fim-global-mode -1)
        (call-process "systemctl" nil 0 nil "--user" "stop" "llama-fim.service")
        (message "FIM aus, llama-fim gestoppt"))
    (call-process "systemctl" nil nil nil "--user" "start" "llama-fim.service")
    (sleep-for 0.5)   ; stürzt der Dienst gleich ab (llama.cpp fehlt), ist er danach nicht mehr aktiv
    (if (/= 0 (call-process "systemctl" nil nil nil "--user" "is-active" "--quiet" "llama-fim.service"))
        (message "llama-fim startet nicht – ist llama.cpp installiert? journalctl --user -u llama-fim")
      (saos-fim-global-mode 1)
      (message "FIM an (Qwen2.5-Coder lädt kurz) – TAB übernimmt den grauen Vorschlag"))))

(provide 'saos-fim)
;;; saos-fim.el ends here
