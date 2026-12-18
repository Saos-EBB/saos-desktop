;;; saos-keys.el --- meine Belegung, sonst nichts -*- lexical-binding: t -*-
;; Alle Emacs-Standardtasten fliegen raus (C-x, C-c, M-…, F-Tasten …).
;; Übrig bleiben nur: Tippen, Pfeile/Pos1/Ende/Bild↑↓, Enter, Rücktaste, Entf, Tab, Maus,
;; Shift+Pfeile zum Markieren, C-g/Esc als Notbremse – und die Tasten unten.
;; Freigegeben für eigene Shortcuts (mit Strg/Alt/Shift in allen Kombis):
;;   q w e a s d f y x c v t g b 1-5 0 9 ^ + ü ä # ö p l - . , ß
;; Spickzettel dazu: ~/.config/saos-keys/3-emacs.txt (Meta+´). Bei Änderungen mitpflegen.

(require 'seq)

;;; 1) Globale Map neu: nur das Minimum
(defun saos-keys--minimum ()
  "Neue globale Map: Tippen, Navigation, Maus. Alle Kombis mit Strg/Alt/F-Tasten weg."
  (let ((neu (make-keymap))
        (weg '(f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 f11 f12 f13 f14 f15 f16 f17 f18 f19 f20
               insert insertchar help menu undo redo again find execute open cut copy paste)))
    ;; Tippen: alle druckbaren Zeichen
    (set-char-table-range (nth 1 neu) (cons 32 (max-char)) #'self-insert-command)
    ;; Aus der alten Map nur Funktionstasten/Maus/Menü ohne Strg/Alt übernehmen
    ;; (Pfeile, Pos1, Ende, Bild↑↓, Mausklicks, Mausrad, Fenster-Ereignisse).
    (map-keymap
     (lambda (ev bindung)
       (when (symbolp ev)
         (let ((mods (event-modifiers ev)))
           (when (and (not (seq-intersection mods '(control meta super hyper alt)))
                      (or (not (memq 'shift mods))                 ; Shift nur bei Maus
                          (seq-intersection mods '(click down drag double triple)))
                      (not (memq (event-basic-type ev) weg)))
             (define-key neu (vector ev) bindung)))))
     global-map)
    (keymap-set neu "RET" #'newline)
    (keymap-set neu "TAB" #'indent-for-tab-command)
    (keymap-set neu "DEL" #'delete-backward-char)
    (keymap-set neu "<delete>" #'delete-forward-char)
    (keymap-set neu "<deletechar>" #'delete-forward-char)
    (keymap-set neu "C-g" #'keyboard-quit)                ; Notbremse, immer
    (keymap-set neu "<escape>" #'keyboard-escape-quit)    ; Esc = abbrechen
    (use-global-map neu)
    (setq global-map neu)))
(saos-keys--minimum)

(setq shift-select-mode t)       ; Shift+Pfeile markieren
(delete-selection-mode 1)        ; Tippen/Einfügen ersetzt die Markierung

;;; 2) Hilfsbefehle
(defvar saos-dired--ablage nil "(kopieren|verschieben . Dateien) für Strg+V im Dateimanager.")

(defun saos-dired--ablegen (art)
  (let ((dateien (dired-get-marked-files)))
    (setq saos-dired--ablage (cons art dateien))
    (message "%d Datei(en) zum %s bereit – Strg+V im Zielordner" (length dateien)
             (if (eq art 'kopieren) "Kopieren" "Verschieben"))))

(defun saos-dired--einfuegen ()
  (unless saos-dired--ablage (user-error "Nichts kopiert oder ausgeschnitten"))
  (let ((ziel (dired-current-directory)) (art (car saos-dired--ablage)))
    (dolist (f (cdr saos-dired--ablage))
      (let ((neu (expand-file-name (file-name-nondirectory (directory-file-name f)) ziel)))
        (cond ((eq art 'verschieben) (rename-file f neu 1))
              ((file-directory-p f) (copy-directory f neu t t))
              (t (copy-file f neu 1 t)))))
    (when (eq art 'verschieben) (setq saos-dired--ablage nil))
    (revert-buffer)
    (message "Eingefügt")))

(defun saos-kopieren ()
  "Markierung kopieren; ohne Markierung die ganze Zeile. Im Dateimanager: Dateien."
  (interactive)
  (cond ((derived-mode-p 'dired-mode) (saos-dired--ablegen 'kopieren))
        ((use-region-p) (kill-ring-save (region-beginning) (region-end)))
        (t (kill-ring-save (line-beginning-position) (line-beginning-position 2))
           (message "Zeile kopiert"))))

(defun saos-ausschneiden ()
  "Markierung ausschneiden; ohne Markierung die ganze Zeile. Im Dateimanager: Dateien."
  (interactive)
  (cond ((derived-mode-p 'dired-mode) (saos-dired--ablegen 'verschieben))
        ((use-region-p) (kill-region (region-beginning) (region-end)))
        (t (kill-region (line-beginning-position) (line-beginning-position 2)))))

(defun saos-einfuegen ()
  "Einfügen. Im Dateimanager: kopierte/ausgeschnittene Dateien hierher."
  (interactive)
  (if (derived-mode-p 'dired-mode) (saos-dired--einfuegen)
    (when (use-region-p) (delete-region (region-beginning) (region-end)))
    (yank)))

(defun saos-raus ()
  "Alt+↑: aus der Datei in den Dateimanager, im Dateimanager einen Ordner hoch."
  (interactive)
  (if (derived-mode-p 'dired-mode) (dired-up-directory) (dired-jump)))

(defun saos-rein ()
  "Alt+↓: im Dateimanager Datei/Ordner öffnen."
  (interactive)
  (when (derived-mode-p 'dired-mode) (dired-find-file)))

(defun saos-schrift-normal () (interactive) (text-scale-set 0))

;; Fenster: teilen springt gleich ins neue Fenster; Größe schiebt die Trennlinie in Pfeilrichtung.
(defun saos-fenster-rechts () "Rechts daneben teilen." (interactive)
  (select-window (split-window-right)))
(defun saos-fenster-unten () "Darunter teilen." (interactive)
  (select-window (split-window-below)))

(defun saos-fenster--linie (seite waagrecht schritt)
  "Trennlinie um SCHRITT verschieben; SEITE (right/below) sagt, ob dort ein Nachbar ist."
  (let ((gegen (if (eq seite 'right) 'left 'above)))
    (cond ((window-in-direction seite) (enlarge-window schritt waagrecht))
          ((window-in-direction gegen) (enlarge-window (- schritt) waagrecht))
          (t (message "Kein Nachbarfenster in dieser Richtung")))))
(defun saos-linie-links  () (interactive) (saos-fenster--linie 'right t -4))
(defun saos-linie-rechts () (interactive) (saos-fenster--linie 'right t 4))
(defun saos-linie-hoch   () (interactive) (saos-fenster--linie 'below nil -2))
(defun saos-linie-runter () (interactive) (saos-fenster--linie 'below nil 2))

;;; 3) Meine Tasten – eigene Ebene, die vor allen Modus-Tasten gewinnt
;; (sonst würde z. B. ein Programmier-Modus Strg+C für sich beanspruchen)
(defvar saos-keys-map
  (define-keymap
    ;; Dateien
    "C-s"   #'save-buffer               ; speichern
    "C-S-s" #'write-file                ; speichern unter
    "C-e"   #'find-file                 ; öffnen / neue Datei
    "C-w"   #'kill-current-buffer       ; Datei schließen
    "C-q"   #'save-buffers-kill-terminal ; Emacs beenden
    ;; Bearbeiten
    "C-a"   #'mark-whole-buffer         ; alles markieren
    "C-c"   #'saos-kopieren
    "C-x"   #'saos-ausschneiden
    "C-v"   #'saos-einfuegen
    "C-y"   #'undo-only                 ; rückgängig (y = unten links auf QWERTZ)
    "C-S-y" #'undo-redo                 ; wiederholen
    "C-f"   #'isearch-forward           ; in Datei suchen
    "C-S-f" #'project-find-regexp       ; im Projekt suchen
    "C-t"   #'query-replace             ; ersetzen („tauschen“)
    "C-l"   #'goto-line                 ; zu Zeile
    "C-#"   #'comment-line              ; Zeile/Markierung aus-/einkommentieren
    "C-<backspace>" #'backward-kill-word
    "C-<delete>"    #'kill-word
    ;; Bewegen (mit Shift = markieren)
    "C-<left>"  #'left-word
    "C-<right>" #'right-word
    "C-<up>"    #'backward-paragraph
    "C-<down>"  #'forward-paragraph
    "C-<home>"  #'beginning-of-buffer
    "C-<end>"   #'end-of-buffer
    ;; Navigation: Alt+Pfeile = rein/raus/zurück/vor
    "M-<left>"  #'previous-buffer
    "M-<right>" #'next-buffer
    "M-<up>"    #'saos-raus
    "M-<down>"  #'saos-rein
    ;; Befehle, Ansicht, Fenster
    "C-p"   #'execute-extended-command  ; Befehlssuche (jeder Befehl per Name)
    "M-x"   #'execute-extended-command
    "C-+"   #'text-scale-increase
    "C--"   #'text-scale-decrease
    "C-0"   #'saos-schrift-normal
    "C-<wheel-up>"   #'mouse-wheel-text-scale   ; Strg+Mausrad = Zoom
    "C-<wheel-down>" #'mouse-wheel-text-scale
    "C-ö"   #'other-window              ; ins andere Fenster
    "C-ä"   #'delete-other-windows      ; nur dieses Fenster behalten
    ;; Fenster: Alt+WASD = springen, +Shift = tauschen, +Strg = Größe
    "M-e" #'saos-fenster-rechts         ; nebeneinander teilen
    "M-y" #'saos-fenster-unten          ; untereinander teilen
    "M-q" #'delete-window               ; Fenster zu (Datei bleibt offen)
    "M-g" #'balance-windows             ; alle gleich groß
    "M-w" #'windmove-up
    "M-a" #'windmove-left
    "M-s" #'windmove-down
    "M-d" #'windmove-right
    "M-W" #'windmove-swap-states-up
    "M-A" #'windmove-swap-states-left
    "M-S" #'windmove-swap-states-down
    "M-D" #'windmove-swap-states-right
    "C-M-w" #'saos-linie-hoch
    "C-M-a" #'saos-linie-links
    "C-M-s" #'saos-linie-runter
    "C-M-d" #'saos-linie-rechts
    ;; "Actionbar" 1-5
    "C-1" #'project-find-file           ; Datei im Projekt
    "C-2" #'switch-to-buffer            ; offene Dateien
    "C-3" #'dired-jump                  ; Dateimanager hier
    "C-4" #'xref-find-definitions       ; zur Definition
    "C-5" #'eglot-code-actions          ; Quick-Fix / Refactor
    "C-S-l" #'saos-format               ; formatieren (passiert auch beim Speichern)
    "C-S-t" #'eglot-rename              ; Name überall im Projekt umbenennen (Strg+T = Text ersetzen)
    ;; Shift-Leiste: Gegenstücke
    "C-!" #'project-find-regexp         ; im Projekt suchen
    "C-$" #'xref-go-back                ; zurück von Definition
    ;; Web
    "C-6" #'saos-dev-server             ; Dev-Server starten / anzeigen
    "C-^" #'saos-dev-stop               ; stoppen
    "C-7" #'saos-open-browser           ; localhost im Browser
    "C-8" #'project-compile             ; beliebiger Befehl im Projekt
    ;; Autocomplete: lokales Qwen2.5-Coder an/aus (TAB übernimmt den grauen Vorschlag)
    "C-'" #'saos-fim-umschalten)
  "Meine Tasten. Gewinnen gegen Modus-Tasten (emulation-mode-map-alists).")

(defvar-local saos-keys--an t "Nil in der Eingabezeile, dort gelten die Tasten unten.")
(add-to-list 'emulation-mode-map-alists `((saos-keys--an . ,saos-keys-map)))
(add-hook 'minibuffer-setup-hook (lambda () (setq saos-keys--an nil)))

;; Eingabezeile unten: nur Kopieren/Einfügen/Rückgängig
(keymap-set minibuffer-local-map "C-c" #'saos-kopieren)
(keymap-set minibuffer-local-map "C-x" #'saos-ausschneiden)
(keymap-set minibuffer-local-map "C-v" #'saos-einfuegen)
(keymap-set minibuffer-local-map "C-y" #'undo-only)

;; Suche (nach Strg+F): Strg+F/↓ nächster, ↑ voriger Treffer, Strg+V einfügen, Esc abbrechen
(keymap-set isearch-mode-map "C-f" #'isearch-repeat-forward)
(keymap-set isearch-mode-map "<down>" #'isearch-repeat-forward)
(keymap-set isearch-mode-map "<up>" #'isearch-repeat-backward)
(keymap-set isearch-mode-map "C-v" #'isearch-yank-kill)
(keymap-set isearch-mode-map "<escape>" #'isearch-cancel)

;;; 4) Dateimanager: Buchstaben raus, Pfeile/Strg/F-Tasten rein
(defun saos-dired-markieren ()
  "Datei markieren bzw. Markierung weg, dann eine Zeile runter."
  (interactive)
  (if (eq (char-after (line-beginning-position)) dired-marker-char)
      (dired-unmark 1)
    (dired-mark 1)))

(defun saos-dired-neue-datei ()
  "Neue Datei in diesem Ordner."
  (interactive)
  (find-file (read-file-name "Neue Datei: " (dired-current-directory))))

(with-eval-after-load 'dired
  (setcdr dired-mode-map nil)
  (keymap-set dired-mode-map "RET" #'dired-find-file)          ; rein (auch Alt+↓)
  (keymap-set dired-mode-map "<escape>" #'quit-window)         ; schließen
  (keymap-set dired-mode-map "<f2>" #'dired-do-rename)           ; umbenennen
  (keymap-set dired-mode-map "<delete>" #'dired-do-delete)     ; löschen (fragt nach)
  (keymap-set dired-mode-map "C-n" #'saos-dired-neue-datei)    ; neue Datei
  (keymap-set dired-mode-map "C-S-n" #'dired-create-directory) ; neuer Ordner
  (keymap-set dired-mode-map "SPC" #'saos-dired-markieren)     ; mehrere markieren
  (keymap-set dired-mode-map "<insert>" #'saos-dired-markieren)
  (keymap-set dired-mode-map "<follow-link>" 'mouse-face)      ; Klick öffnet
  (keymap-set dired-mode-map "<mouse-2>" #'dired-mouse-find-file))
;; Strg+C/X/V im Dateimanager kommen aus saos-kopieren/-ausschneiden/-einfuegen.
(setq global-auto-revert-non-file-buffers t)   ; Ordneransicht aktualisiert sich selbst

(provide 'saos-keys)
;;; saos-keys.el ends here
