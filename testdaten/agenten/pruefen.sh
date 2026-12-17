#!/usr/bin/env bash
# Prüft saos-agenten-daten gegen die Fixture: kopiert sie nach mktemp -d, setzt die mtimes aus mtimes.txt,
# liest mit festen SAOS_AGENTEN_*-Variablen und vergleicht per diff mit erwartet.json (Exit 0 bei Gleichheit).
# Mit --neu wird erwartet.json neu geschrieben (danach von Hand gegen die Fixture prüfen!).
set -eu
hier=$(cd "$(dirname "$0")" && pwd)
bin="$hier/../../dotfiles/bin/.local/bin/saos-agenten-daten"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -a "$hier/claude" "$hier/proc" "$hier/tmp" "$tmp/"
# Alles zunächst alt, dann die festen Zeiten (Dateien vor Ordnern, wie in mtimes.txt)
find "$tmp" -exec touch -h -d @1790000000 {} +
while read -r pfad epoch; do
  touch -d "@$epoch" "$tmp/$pfad"
done < "$hier/mtimes.txt"
SAOS_AGENTEN_CLAUDE="$tmp/claude" SAOS_AGENTEN_TMP="$tmp/tmp" SAOS_AGENTEN_PROC="$tmp/proc" \
SAOS_AGENTEN_JETZT=1797500000 PYTHONDONTWRITEBYTECODE=1 python3 "$bin" --json > "$tmp/ist.json"
if [ "${1:-}" = "--neu" ]; then
  cp "$tmp/ist.json" "$hier/erwartet.json"
  echo "erwartet.json neu geschrieben"
  exit 0
fi
diff -u "$hier/erwartet.json" "$tmp/ist.json" && echo "agenten-daten: ok"
