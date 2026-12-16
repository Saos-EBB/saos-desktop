;;; saos-look.el --- Aussehen -*- lexical-binding: t -*-
;; Eingebautes Theme als Basis. Später: eigenes Theme mit (deftheme saos).
(load-theme 'modus-vivendi t)

;; Schrift: Name anpassen an das, was installiert ist.
(set-face-attribute 'default nil :family "JetBrains Mono" :height 120)

;; Glas-Look unter Hyprland: nur der Hintergrund transparent, Text bleibt scharf.
;; Funktioniert nur mit pgtk-Build – Emacs 31.1 aus Fedora 45 ist pgtk (geprüft 13.12.2026).
(add-to-list 'default-frame-alist '(alpha-background . 88))

;; Ruhiger Rand.
(add-to-list 'default-frame-alist '(internal-border-width . 16))

(setq ring-bell-function #'ignore)
(global-display-line-numbers-mode 1)

;;; Orientierung: wo bin ich, in welchem Buffer, was ist das?
;; 1) Aktives Fenster: Leiste unten lila + "▶", inaktive Fenster: Leiste grau.
;;    Zwischen Fenstern eine sichtbare Trennlinie.
(set-face-attribute 'mode-line-active nil
                    :background "#6a35c8" :foreground "#ffffff" :weight 'bold
                    :box '(:line-width 5 :color "#6a35c8"))
(set-face-attribute 'mode-line-inactive nil
                    :background "#1e1e24" :foreground "#8a8a94" :weight 'normal
                    :box '(:line-width 5 :color "#1e1e24"))
(setq window-divider-default-places t
      window-divider-default-right-width 3
      window-divider-default-bottom-width 3)
(dolist (f '(window-divider window-divider-first-pixel window-divider-last-pixel))
  (set-face-attribute f nil :foreground "#4a4a55"))
(window-divider-mode 1)

;; 2) Cursorzeile leicht lila hinterlegt, Cursor nur im aktiven Fenster.
(setq hl-line-sticky-flag nil)                       ; Markierung nur im aktiven Fenster
(global-hl-line-mode 1)
(set-face-attribute 'hl-line nil :background "#2c2340" :extend t)
(setq-default cursor-in-non-selected-windows nil)

;; 3) Leiste mit allem, was man wissen will:
;;    ▶ Art  Name  ●/✓  Ordner              Zeile:Spalte  Modus
(defun saos-look--art ()
  "Was für ein Buffer ist das? Kurzes Wort für die Leiste."
  (cond ((minibufferp) "Eingabe")
        (buffer-file-name "Datei")
        ((derived-mode-p 'dired-mode) "Ordner")
        ((derived-mode-p 'term-mode 'eshell-mode 'comint-mode 'vterm-mode) "Terminal")
        ((string-prefix-p "*" (buffer-name)) "System")
        ((string-prefix-p " " (buffer-name)) "intern")
        (t "Buffer")))

(defun saos-look--zustand ()
  "Gespeichert / ungespeichert / schreibgeschützt (nur bei Dateien)."
  (cond ((not buffer-file-name) "")
        (buffer-read-only "  🔒 nur lesen")
        ((buffer-modified-p) "  ● UNGESPEICHERT")
        (t "  ✓ gespeichert")))

(defun saos-look--ordner ()
  "Ordner des Buffers; lang -> nur die letzten zwei Ordner, damit rechts Platz bleibt."
  (let ((d (abbreviate-file-name default-directory)))
    (if (<= (length d) 40) d
      (concat "…/" (mapconcat #'identity (last (split-string d "/" t) 2) "/") "/"))))

(setq-default
 mode-line-format
 '((:eval (if (mode-line-window-selected-p) " ▶ " "   "))
   (:eval (format "[%s]  " (saos-look--art)))
   "%b"
   (:eval (saos-look--zustand))
   (:eval (propertize (concat "    " (saos-look--ordner))
                      'face '(:weight normal)))
   mode-line-format-right-align
   "Z %l : S %c    "
   (:eval (format-mode-line mode-name))
   "  "))

(provide 'saos-look)
;;; saos-look.el ends here
