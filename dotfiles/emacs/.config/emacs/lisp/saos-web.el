;;; saos-web.el --- Webentwicklung: Dev-Server, Browser, HTML/CSS -*- lexical-binding: t -*-
(require 'project)
(require 'compile)

;; 1) mise-Tools (node, npm, Language-Server) für Emacs sichtbar machen.
;;    Aus Hyprland gestartet sieht Emacs dein Shell-PATH nicht -> Shims-Ordner rein.
(let ((shims (expand-file-name "~/.local/share/mise/shims")))
  (setenv "PATH" (concat shims ":" (getenv "PATH")))
  (add-to-list 'exec-path shims))

;; 2) HTML/CSS/JSON mit Tree-sitter.
(add-to-list 'major-mode-remap-alist '(mhtml-mode . html-ts-mode))
(add-to-list 'major-mode-remap-alist '(css-mode . css-ts-mode))
(add-to-list 'major-mode-remap-alist '(js-json-mode . json-ts-mode))
;; LSP für HTML/CSS: `npm i -g vscode-langservers-extracted` ([PRÜFEN]: eglot erkennt es selbst)
(dolist (hook '(html-ts-mode-hook css-ts-mode-hook json-ts-mode-hook))
  (add-hook hook #'eglot-ensure))

;; 3) Dev-Server: ein Buffer pro Projekt, läuft im Hintergrund weiter.
;;    Anderer Befehl pro Projekt: .dir-locals.el -> ((nil . ((saos-dev-command . "pnpm dev"))))
(defvar saos-dev-command "npm run dev" "Befehl zum Starten des Dev-Servers.")
(defvar saos-dev-url "http://localhost:3000" "Adresse, die im Browser geöffnet wird.")
(put 'saos-dev-command 'safe-local-variable #'stringp)
(put 'saos-dev-url 'safe-local-variable #'stringp)

(defun saos--dev-buffer-name ()
  (format "*dev: %s*" (file-name-nondirectory
                       (directory-file-name (project-root (project-current t))))))

(defun saos-dev-server ()
  "Dev-Server im Projekt-Root starten, oder seinen Buffer zeigen, wenn er schon läuft."
  (interactive)
  (let* ((name (saos--dev-buffer-name))
         (buf (get-buffer name)))
    (if (and buf (get-buffer-process buf))
        (pop-to-buffer buf)
      (let ((default-directory (project-root (project-current t)))
            (compilation-buffer-name-function (lambda (_mode) name)))
        (compile saos-dev-command t)))))   ; t = interaktiv (Eingaben möglich)

(defun saos-dev-stop ()
  "Dev-Server des aktuellen Projekts stoppen."
  (interactive)
  (let ((buf (get-buffer (saos--dev-buffer-name))))
    (when (and buf (get-buffer-process buf))
      (interrupt-process (get-buffer-process buf))
      (message "Dev-Server gestoppt"))))

(defun saos-open-browser ()
  "Dev-URL im Standard-Browser öffnen."
  (interactive)
  (browse-url saos-dev-url))

(provide 'saos-web)
;;; saos-web.el ends here
