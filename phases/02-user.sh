#!/usr/bin/env bash
# Phase 02, Teil User (läuft als Login-User, von 02-desktop.sh per sudo -u gestartet).
# Dotfiles per stow verlinken, Graffiti-Schriften holen, Config prüfen. Idempotent.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ok()   { printf '\e[32m  ✓ %s\e[0m\n' "$*"; }
warn() { printf '\e[35m  ! %s\e[0m\n' "$*"; }
die()  { printf '\e[31m  ✗ %s\e[0m\n' "$*" >&2; exit 1; }

PAKETE=(hypr bin kitty cava quickshell systemd)
heute=$(date +%Y%m%d)

# Alles, was stow ersetzen würde und kein Symlink ins Repo ist, wegsichern
for p in "${PAKETE[@]}"; do
  ( cd "$REPO/dotfiles/$p" && find . -type f -o -type l ) | while read -r rel; do
    ziel="$HOME/${rel#./}"
    if [ -e "$ziel" ] && [ ! -L "$ziel" ]; then
      mv "$ziel" "$ziel.bak-$heute"
      warn "gesichert: ${ziel/#$HOME/~} → .bak-$heute"
    fi
  done
done
mkdir -p "$HOME/.local/bin" "$HOME/.config"
stow --no-folding -d "$REPO/dotfiles" -t "$HOME" -R "${PAKETE[@]}"
ok "stow: ${PAKETE[*]}"
systemctl --user daemon-reload 2>/dev/null || true

# Graffiti-Schriften (Personal Use Only → nie in dieses Repo): nur fonts/ aus SAOS.ME holen
SAOS="$HOME/dev/SAOS.ME"
if [ ! -d "$SAOS/.git" ]; then
  git clone -q --filter=blob:none --sparse https://github.com/Saos-EBB/SAOS.ME.git "$SAOS" \
    && git -C "$SAOS" sparse-checkout set fonts \
    || warn "SAOS.ME nicht geklont (gh auth?) – Uhr nutzt JetBrains Mono"
fi
ZIEL="$HOME/.local/share/fonts/saos/graffiti"
if [ -d "$SAOS/fonts" ]; then
  mkdir -p "$ZIEL"
  cp -u "$SAOS"/fonts/*.{ttf,otf} "$ZIEL"/ 2>/dev/null || true
  fc-cache -f "$HOME/.local/share/fonts" >/dev/null
  # Jede Schrift aus saos-lock muss fontconfig kennen
  fehlt=0
  while IFS= read -r name; do
    fc-list : family | sed "s/\\\\//g" | grep -qiF "$name" || { warn "Schrift fehlt: $name"; fehlt=1; }
  done < <(sed -n '/^SCHRIFTEN=(/,/^)/p' "$HOME/.local/bin/saos-lock" | grep -oP '^\s*"\K[^"]+')
  [ $fehlt -eq 0 ] && ok "Graffiti-Schriften da ($(ls "$ZIEL" | wc -l) Dateien)"
fi

mkdir -p "$HOME/.local/state/saos" "$HOME/.cache/saos"

# Hyprland-Config prüfen (startet nichts, nur Parser)
if Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" 2>&1 | grep -q '^config ok'; then
  ok "hyprland.lua: config ok"
else
  Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" 2>&1 | tail -20
  die "hyprland.lua hat Fehler"
fi
