#!/usr/bin/env bash
# Phase 06 – Kontrolle: Pakete, COPRs, Gast, Sperrbildschirm, Brave. Danach Snapshot "setup-done".
# Ändert nur: dnf-Markierung (Keep-Liste = "user") und den Abschluss-Snapshot.
source "$(dirname "$0")/../lib/common.sh"
need_root

fehler=0
fail() { printf '\e[31m  ✗ %s\e[0m\n' "$*"; fehler=1; }

info "06 – Pakete gegen packages.txt"
tmp=$(mktemp -d)
keep_list | sort -u > "$tmp/keep"
grep -oE '^[A-Za-z0-9][^ #]*' "$REPO/packages-basis.txt" | sort -u > "$tmp/basis"
fehlt=$(while read -r p; do rpm -q "$p" >/dev/null 2>&1 || echo "$p"; done < "$tmp/keep")
[ -z "$fehlt" ] && ok "alle $(wc -l < "$tmp/keep") Pakete der Keep-Liste installiert" || fail "nicht installiert: $(echo $fehlt)"
# Was auf der Liste steht, soll autoremove nie als bloße Abhängigkeit wegräumen
xargs -a "$tmp/keep" dnf mark -y user >/dev/null 2>&1 < /dev/null || true
dnf repoquery --userinstalled --qf '%{name}\n' 2>/dev/null | sort -u > "$tmp/user"
extra=$(comm -23 "$tmp/user" "$tmp/keep" | comm -23 - "$tmp/basis")
[ -z "$extra" ] && ok "nichts installiert, was nicht in packages.txt steht" || fail "installiert, aber nicht in packages.txt: $(echo $extra)"
rm -rf "$tmp"

info "06 – COPRs dokumentiert"
while read -r copr; do
  [ -n "$copr" ] || continue
  kurz=${copr#*/}
  grep -qF "$kurz" "$REPO/docs/decisions.md" && ok "COPR $kurz in decisions.md" || fail "COPR $kurz fehlt in docs/decisions.md"
done < <(dnf copr list 2>/dev/null)

info "06 – Hyprland gepinnt"
dnf versionlock list 2>/dev/null | grep -q 'name: hyprland$' && ok "hyprland versionlock" || fail "hyprland nicht gepinnt"

info "06 – Gast"
id -nG gast | grep -qw wheel && fail "gast ist in wheel" || ok "gast nicht in wheel"
passwd -S gast | grep -qE ' (L|LK) ' && ok "gast: Passwort gesperrt" || fail "gast: Passwort nicht gesperrt"
grep -q 'SAOS Phase 04' /etc/pam.d/sddm && ok "SDDM-Ausnahme für gast" || fail "PAM-Regel in /etc/pam.d/sddm fehlt"
lsattr /home/gast/.config/hypr/hyprland.lua 2>/dev/null | grep -q -- '-i-' && ok "Gast-Config unveränderbar" || fail "Gast-Config nicht chattr +i"

info "06 – Login + Sperrbildschirm"
systemctl is-enabled sddm >/dev/null && [ "$(systemctl get-default)" = graphical.target ] && ok "SDDM beim Booten" || fail "SDDM/graphical.target"
H=$(getent passwd "$SETUP_USER" | cut -d: -f6)
for f in .config/hypr/hyprlock.conf .config/hypr/hypridle.conf .local/bin/saos-lock .local/bin/saos-lockpuls; do
  [ -e "$H/$f" ] && ok "$f" || fail "$f fehlt"
done

info "06 – Brave-Policies"
python3 -m json.tool /etc/brave/policies/managed/debloat.json >/dev/null 2>&1 && ok "debloat.json gültig (Sicht-Check: brave://policy)" || fail "debloat.json fehlt/kaputt"

if [ $fehler -ne 0 ]; then
  die "06: Abweichungen oben – kein Snapshot setup-done"
fi
snap "setup-done"
info "06 fertig – Setup abgeschlossen"
