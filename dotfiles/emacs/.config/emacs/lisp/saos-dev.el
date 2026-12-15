;;; saos-dev.el --- Programmieren, sprachunabhängig -*- lexical-binding: t -*-
;; Alles hier ist in Emacs eingebaut: eglot (LSP), treesit, which-key,
;; completion-preview, editorconfig. Kein Paket nötig.
;; Sprachen: TS/JS/HTML/CSS/JSON (saos-web.el), C, C++, Java, Python, SQL (hier).
;; Formatieren: saos-format.el.

(require 'eglot)

;; Tree-sitter-Modes statt der alten Modes verwenden.
;; Grammatiken kommen aus Fedora (libtree-sitter-*), SQL hat keine -> normales sql-mode.
(setq major-mode-remap-alist
      '((js-mode . js-ts-mode)
        (c-mode . c-ts-mode)
        (c++-mode . c++-ts-mode)
        (c-or-c++-mode . c-or-c++-ts-mode)
        (java-mode . java-ts-mode)
        (python-mode . python-ts-mode)))
(add-to-list 'auto-mode-alist '("\\.ts\\'" . typescript-ts-mode))
(add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
(add-to-list 'auto-mode-alist '("\\.[cm]js\\'" . js-ts-mode))

;; Sprachserver (Installation: phases/05-*.sh)
;;   TS/JS   tsc --lsp        (npm typescript@7)
;;   C/C++   clangd           (dnf clang-tools-extra) – Projekte brauchen compile_commands.json
;;                            oder compile_flags.txt, sonst rät clangd die Header
;;   Java    jdtls            (~/.local/opt/jdtls, JDK 25 aus dnf)
;;   Python  basedpyright     (npm), Linter/Formatter ruff (dnf)
;;   SQL     sqls             (~/.local/bin), Verbindungen in ~/.config/sqls/config.yml
(setf (alist-get '(python-mode python-ts-mode) eglot-server-programs nil nil #'equal)
      '("basedpyright-langserver" "--stdio"))
(add-to-list 'eglot-server-programs '(sql-mode "sqls"))
;; TS/JS: TypeScript 7 (global per npm) hat den Sprachserver eingebaut, kein tsserver mehr
;; -> typescript-language-server geht damit nicht, also direkt `tsc --lsp`.
(add-to-list 'eglot-server-programs
             '(((js-mode :language-id "javascript") (js-ts-mode :language-id "javascript")
                (tsx-ts-mode :language-id "typescriptreact")
                (typescript-ts-mode :language-id "typescript"))
               "tsc" "--lsp" "--stdio"))

;; jdtls: eigener Arbeitsordner pro Projekt (sonst teilen sich alle Projekte einen Cache)
(defun saos-jdtls (_interaktiv project)
  (list "jdtls" "-data"
        (expand-file-name (md5 (project-root project)) "~/.cache/jdtls/")))
(setf (alist-get '(java-mode java-ts-mode) eglot-server-programs nil nil #'equal)
      #'saos-jdtls)

;; SQL: Postgres als Standard (Hervorhebung + sqls + sql-formatter)
(setq sql-product 'postgres)

;; LSP automatisch starten. Neue Sprache = Hook hier + Server installieren.
(dolist (hook '(typescript-ts-mode-hook tsx-ts-mode-hook js-ts-mode-hook
                c-ts-mode-hook c++-ts-mode-hook java-ts-mode-hook python-ts-mode-hook
                sql-mode-hook))
  (add-hook hook #'eglot-ensure))

;; Einrückung passend zu den Formattern: Python 4, Rest 2 (clang-format LLVM, Google-Java, prettier)
;; (Formatter haben eh das letzte Wort beim Speichern)
(setq c-ts-mode-indent-offset 2
      java-ts-mode-indent-offset 2           ; = google-java-format
      python-indent-offset 4
      js-indent-level 2
      typescript-ts-mode-indent-offset 2
      css-indent-offset 2)

;; Emacs 31 zeigt Fehler/Warnungen nur in "vertrauenswürdigen" Ordnern an
(setq trusted-content '("~/dev/" "~/sandbox/"))

(setq eglot-autoshutdown t                 ; Server aus, wenn letzte Datei zu
      eglot-events-buffer-config '(:size 0)) ; kein Protokoll-Buffer (schneller)

(which-key-mode 1)               ; zeigt nach einem Prefix, welche Tasten gehen
(global-completion-preview-mode 1) ; Inline-Vorschlag beim Tippen
(editorconfig-mode 1)

(provide 'saos-dev)
;;; saos-dev.el ends here
