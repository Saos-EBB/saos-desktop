;;; saos-dev.el --- Programmieren, sprachunabhängig -*- lexical-binding: t -*-
;; Alles hier ist in Emacs eingebaut: eglot (LSP), treesit, which-key,
;; completion-preview, editorconfig. Kein Paket nötig.

;; Tree-sitter-Modes statt der alten Modes verwenden.
(setq major-mode-remap-alist
      '((js-mode . js-ts-mode)
        (c-mode . c-ts-mode)
        (c++-mode . c++-ts-mode)
        (java-mode . java-ts-mode)
        (python-mode . python-ts-mode)))
(add-to-list 'auto-mode-alist '("\\.ts\\'" . typescript-ts-mode))
(add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
;; Grammars einmalig holen: M-x treesit-install-language-grammar

;; LSP automatisch starten. Neue Sprache = eine Zeile + Language-Server installieren.
;; Server (per mise/npm/dnf): typescript-language-server, clangd, jdtls, pyright ...
(dolist (hook '(typescript-ts-mode-hook tsx-ts-mode-hook js-ts-mode-hook
                c-ts-mode-hook c++-ts-mode-hook java-ts-mode-hook python-ts-mode-hook))
  (add-hook hook #'eglot-ensure))

(which-key-mode 1)               ; zeigt nach einem Prefix, welche Tasten gehen
(global-completion-preview-mode 1) ; Inline-Vorschlag beim Tippen
(editorconfig-mode 1)

(provide 'saos-dev)
;;; saos-dev.el ends here
