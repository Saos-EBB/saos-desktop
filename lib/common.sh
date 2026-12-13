# Gemeinsame Helfer für alle Phasen. Wird per `source` geladen.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP_USER="${SUDO_USER:-$USER}"   # Login-User (USER), auch wenn per sudo gestartet

ok()   { printf '\e[32m  ✓ %s\e[0m\n' "$*"; }
info() { printf '\e[1;34m== %s\e[0m\n' "$*"; }
warn() { printf '\e[35m  ! %s\e[0m\n' "$*"; }
die()  { printf '\e[31m  ✗ %s\e[0m\n' "$*" >&2; exit 1; }

need_root() { [ "$(id -u)" -eq 0 ] || die "Bitte mit sudo starten: sudo $0"; }

# Pakete aus packages.txt (Spalte 1, ohne Kommentare)
keep_list() { grep -oE '^[A-Za-z0-9][^ #]*' "$REPO/packages.txt"; }

# Paket muss installiert sein UND in packages.txt stehen
require_pkgs() {
  local missing=() p
  for p in "$@"; do
    keep_list | grep -qx "$p" || die "$p steht nicht in packages.txt"
    rpm -q "$p" >/dev/null 2>&1 || missing+=("$p")
  done
  if [ ${#missing[@]} -gt 0 ]; then
    dnf install -y "${missing[@]}"
  fi
  ok "Pakete da: $*"
}

# btrfs-Snapshot (snapper, Config root). Gleiche Beschreibung = kein zweiter Snapshot.
snap() {
  local desc="$1"
  snapper list-configs 2>/dev/null | grep -q "^root " || return 0
  if snapper --csvout --no-headers -c root list --columns description | grep -qxF "$desc"; then
    ok "Snapshot \"$desc\" existiert schon"
  else
    snapper -c root create --cleanup-algorithm number --description "$desc"
    ok "Snapshot \"$desc\" angelegt"
  fi
}
