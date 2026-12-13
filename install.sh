#!/usr/bin/env bash
# Einstieg: führt Phasen der Reihe nach aus. Mit sudo starten.
#   sudo ./install.sh        alle Phasen
#   sudo ./install.sh 01 02  nur diese
source "$(dirname "$0")/lib/common.sh"
need_root

cd "$REPO"
if [ $# -eq 0 ]; then set -- $(ls phases | grep -oE '^[0-9]+[a-z]?' ); fi

for n in "$@"; do
  f=$(ls phases/"$n"-*.sh 2>/dev/null | head -1) || true
  [ -n "$f" ] || die "Phase $n nicht gefunden"
  snap "vor-phase-$n"
  bash "$f" || die "Phase $n fehlgeschlagen – stoppe. Rückweg: snapper -c root list"
done
ok "Fertig: $*"
