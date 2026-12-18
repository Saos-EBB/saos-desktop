#!/usr/bin/env bash
# Phase 05, Teil User: Emacs-Config, Bash-Aliase, Tree-sitter-Grammatiken, Node/LSP prüfen.
source "$(dirname "$0")/../lib/user.sh"

verlinke emacs bash brave llama zed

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
for p in typescript typescript-language-server vscode-langservers-extracted \
         basedpyright prettier sql-formatter bash-language-server; do
  "$MISE" exec -- npm ls -g --depth=0 "$p" >/dev/null 2>&1 || "$MISE" exec -- npm i -g "$p"
done
ok "Node $("$MISE" exec -- node -v), Sprachserver da"

# Emacs: Java-Formatter (mise), jdtls + sqls (keine Pakete in dnf/mise -> Download)
"$MISE" which google-java-format >/dev/null 2>&1 || "$MISE" use -g google-java-format@latest
if [ ! -x "$HOME/.local/opt/jdtls/bin/jdtls" ]; then
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/jdtls.tar.gz" https://download.eclipse.org/jdtls/snapshots/jdt-language-server-latest.tar.gz
  mkdir -p "$HOME/.local/opt/jdtls" && tar -xzf "$tmp/jdtls.tar.gz" -C "$HOME/.local/opt/jdtls"
  rm -r "$tmp"
fi
ln -sfn "$HOME/.local/opt/jdtls/bin/jdtls" "$HOME/.local/bin/jdtls"
if [ ! -x "$HOME/.local/bin/sqls" ]; then
  tmp=$(mktemp -d)
  url=$(curl -fsSL https://api.github.com/repos/sqls-server/sqls/releases/latest \
        | grep -o 'https://[^"]*sqls-linux[^"]*\.zip' | head -1)
  curl -fsSL -o "$tmp/sqls.zip" "$url" && unzip -q "$tmp/sqls.zip" -d "$tmp"
  install -m 755 "$(find "$tmp" -type f -name sqls | head -1)" "$HOME/.local/bin/sqls"
  rm -r "$tmp"
fi
# Shell: shellcheck + shfmt; C#: .NET 10 + csharp-ls + csharpier
for t in shellcheck@latest shfmt@latest dotnet@10; do
  "$MISE" which "${t%@*}" >/dev/null 2>&1 || "$MISE" use -g "$t"
done
# csharp-ls fest auf 0.28.0: ab 0.30 braucht es .NET 11
for t in csharp-ls@0.28.0 csharpier; do
  [ -x "$HOME/.dotnet/tools/${t%@*}" ] || "$MISE" exec -- dotnet tool install -g "$t"
done
ok "Emacs-Sprachserver: jdtls, sqls, basedpyright, bash-language-server, csharp-ls; Formatter: prettier, sql-formatter, google-java-format, shfmt, csharpier"

# agent-tile (Super+A) und local-tile (Meta+Q): Electron-Apps einmalig bauen.
# npm führt Installations-Skripte nicht mehr ungefragt aus → Electron-Download von Hand,
# node-pty per electron-rebuild (braucht gcc-c++). Nur wenn noch nicht gebaut.
for t in agent-tile local-tile; do
  app="$HOME/dev/$t/app"
  [ -d "$app" ] || { warn "$t fehlt in ~/dev – übersprungen"; continue; }
  if [ ! -x "$app/node_modules/electron/dist/electron" ]; then
    ( cd "$app" && "$MISE" exec -- npm install --no-audit --no-fund >/dev/null \
      && "$MISE" exec -- node node_modules/electron/install.js \
      && "$MISE" exec -- npm run rebuild >/dev/null ) || die "$t: Build fehlgeschlagen"
  fi
  ok "$t gebaut (Electron $("$app/node_modules/.bin/electron" --version 2>/dev/null))"
done
