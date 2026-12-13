;;; saos-keys.el --- meine Belegung (WoW-Stil, linke Hand) -*- lexical-binding: t -*-
;; Regel: C-x, C-c und C-g NICHT anfassen, sonst bricht Emacs-Grundverhalten.
;; Schritt für Schritt erweitern: eine Aktion, die du oft brauchst -> eine Taste.

;; "Actionbar" 1-5
(keymap-global-set "C-1" #'project-find-file)     ; Datei im Projekt
(keymap-global-set "C-2" #'switch-to-buffer)      ; offene Buffer
(keymap-global-set "C-3" #'dired-jump)            ; Dateimanager hier
(keymap-global-set "C-4" #'xref-find-definitions) ; zur Definition
(keymap-global-set "C-5" #'eglot-code-actions)    ; Quick-Fix / Refactor

;; Shift-Leiste: Gegenstücke
(keymap-global-set "C-!" #'project-find-regexp)   ; im Projekt suchen
(keymap-global-set "C-$" #'xref-go-back)          ; zurück von Definition

;; Web
(keymap-global-set "C-6" #'saos-dev-server)       ; Dev-Server starten / anzeigen
(keymap-global-set "C-^" #'saos-dev-stop)         ; Shift+6: stoppen
(keymap-global-set "C-7" #'saos-open-browser)     ; localhost im Browser
(keymap-global-set "C-8" #'project-compile)       ; beliebiger Befehl im Projekt (build, test, lint)

;; Autocomplete: lokales Qwen2.5-Coder an/aus (TAB übernimmt den grauen Vorschlag)
(keymap-global-set "C-'" #'saos-fim-umschalten)

(provide 'saos-keys)
;;; saos-keys.el ends here
