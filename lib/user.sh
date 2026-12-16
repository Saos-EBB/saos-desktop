# Helfer für User-Teile der Phasen (laufen als Login-User). Per `source` laden.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ok()   { printf '\e[32m  ✓ %s\e[0m\n' "$*"; }
warn() { printf '\e[35m  ! %s\e[0m\n' "$*"; }
die()  { printf '\e[31m  ✗ %s\e[0m\n' "$*" >&2; exit 1; }

# verlinke <paket>…: dotfiles/<paket> per stow nach ~. Was im Weg liegt und kein
# Symlink ist, wird vorher nach <datei>.bak-JJJJMMTT verschoben.
verlinke() {
  local heute p rel ziel
  heute=$(date +%Y%m%d)
  for p in "$@"; do
    while read -r rel; do
      ziel="$HOME/${rel#./}"
      if [ -e "$ziel" ] && [ ! -L "$ziel" ]; then
        mv "$ziel" "$ziel.bak-$heute"
        warn "gesichert: ${ziel/#$HOME/~} → .bak-$heute"
      fi
    done < <(cd "$REPO/dotfiles/$p" && find . -name __pycache__ -prune -o \( -type f -o -type l \) -print)
  done
  mkdir -p "$HOME/.local/bin" "$HOME/.config"
  stow --no-folding --ignore=__pycache__ -d "$REPO/dotfiles" -t "$HOME" -R "$@"
  systemctl --user daemon-reload 2>/dev/null || true
  ok "stow: $*"
}
