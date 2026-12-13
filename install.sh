#!/usr/bin/env bash
# Einstieg: führt Phasen der Reihe nach aus. Mit sudo starten.
#   sudo ./install.sh        alle Phasen
#   sudo ./install.sh 01 02  nur diese
source "$(dirname "$0")/lib/common.sh"
need_root

cd "$REPO"
# Standard: alle Phasen in C-Sortierung (05 vor 05b), *-user.sh laufen innerhalb ihrer Phase
if [ $# -eq 0 ]; then set -- $(LC_ALL=C ls phases | grep -v -- '-user\.sh$' | grep -oE '^[0-9]+[a-z]?' | LC_ALL=C sort -u); fi

for n in "$@"; do
  f=$(LC_ALL=C ls phases/"$n"-*.sh 2>/dev/null | grep -v -- '-user\.sh$' | head -1) || true
  [ -n "$f" ] || die "Phase $n nicht gefunden"
  snap "vor-phase-$n"
  bash "$f" || die "Phase $n fehlgeschlagen – stoppe. Rückweg: snapper -c root list"
done
ok "Fertig: $*"
