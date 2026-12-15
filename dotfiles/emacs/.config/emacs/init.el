;;; init.el --- lädt nur meine Module -*- lexical-binding: t -*-
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;; Was Emacs über M-x customize selbst schreibt, landet NICHT hier.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror)

(require 'saos-look)   ; Aussehen
(require 'saos-files)  ; Dired, Backups
(require 'saos-dev)    ; LSP, Tree-sitter, Completion
(require 'saos-web)    ; Dev-Server, Browser, HTML/CSS
(require 'saos-format) ; Formatieren beim Speichern + Strg+Shift+L
(require 'saos-rainbow) ; Regenbogen-Klammern im SAOS-Verlauf
(require 'saos-fim)    ; C-': lokales Autocomplete (Qwen2.5-Coder, llama-server :8012)
(require 'saos-keys)   ; meine Belegung (zuletzt, überschreibt alles)
;;; init.el ends here
