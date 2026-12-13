;;; saos-look.el --- Aussehen -*- lexical-binding: t -*-
;; Eingebautes Theme als Basis. Später: eigenes Theme mit (deftheme saos).
(load-theme 'modus-vivendi t)

;; Schrift: Name anpassen an das, was installiert ist.
(set-face-attribute 'default nil :family "JetBrains Mono" :height 120)

;; Glas-Look unter Hyprland: nur der Hintergrund transparent, Text bleibt scharf.
;; Funktioniert nur mit pgtk-Build – Emacs 31.1 aus Fedora 45 ist pgtk (geprüft 13.12.2026).
(add-to-list 'default-frame-alist '(alpha-background . 88))

;; Ruhiger Rand + minimale Modeline: nur Dateiname und Modus.
(add-to-list 'default-frame-alist '(internal-border-width . 16))
(setq-default mode-line-format '("  %b" "   " mode-name))

(setq ring-bell-function #'ignore)
(global-display-line-numbers-mode 1)

(provide 'saos-look)
;;; saos-look.el ends here
