#!/usr/bin/env bash
# Phase 05, Teil User: Emacs-Config, Bash-Aliase, Tree-sitter-Grammatiken, Node/LSP prüfen.
source "$(dirname "$0")/../lib/user.sh"

verlinke emacs bash brave

# Dunkel für GTK/Portal: Brave und Webseiten (prefers-color-scheme) folgen dem
gsettings set org.gnome.desktop.interface color-scheme prefer-dark

# Tree-sitter-Grammatiken einmalig bauen (braucht git + gcc), landen in ~/.config/emacs/tree-sitter
emacs --batch -Q --eval '
(let ((ziel (expand-file-name "~/.config/emacs/tree-sitter")))
  (require (quote treesit))
  (dolist (m (quote (typescript-ts-mode html-ts-mode css-mode json-ts-mode))) (require m nil t))
  (add-to-list (quote treesit-extra-load-path) ziel)
  (dolist (sprache (quote (typescript tsx html css json)))
    (if (treesit-language-available-p sprache)
        (message "TS da: %s" sprache)
      (treesit-install-language-grammar sprache ziel)
      (message "TS neu: %s -> %s" sprache (treesit-language-available-p sprache)))))' 2>&1 \
  | grep -E '^TS ' | sed 's/^/  /'

# Node LTS + Sprachserver über mise (bootstrap.sh hat sie installiert)
MISE="$HOME/.local/bin/mise"
"$MISE" exec -- node -v >/dev/null 2>&1 || "$MISE" use -g node@lts
for p in typescript typescript-language-server vscode-langservers-extracted; do
  "$MISE" exec -- npm ls -g --depth=0 "$p" >/dev/null 2>&1 || "$MISE" exec -- npm i -g "$p"
done
ok "Node $("$MISE" exec -- node -v), Sprachserver da"
