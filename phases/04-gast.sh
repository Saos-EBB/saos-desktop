#!/usr/bin/env bash
# Phase 04 – Gast-User: nur über SDDM ohne Passwort, nur Brave + Lautstärke. Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

GAST=gast
GH=/home/$GAST

info "04 – User $GAST"
if ! id "$GAST" >/dev/null 2>&1; then
  useradd -m -c "Gast" -s /bin/bash "$GAST"
  ok "$GAST angelegt"
fi
id -nG "$GAST" | grep -qw wheel && die "$GAST ist in wheel – darf nicht sein"
# Passwort gesperrt: kein Login über Konsole, su oder SSH (Fedora hat sonst überall nullok)
passwd -l "$GAST" >/dev/null 2>&1 || true
passwd -S "$GAST" | grep -qE " (L|LK) " && ok "Passwort gesperrt, nicht in wheel"

info "04 – SDDM: Gast ohne Passwort (nur hier)"
REGEL='auth        sufficient    pam_succeed_if.so user = gast quiet   # SAOS Phase 04: Gast ohne Passwort, nur SDDM'
if ! grep -q 'SAOS Phase 04' /etc/pam.d/sddm; then
  cp -a /etc/pam.d/sddm "/etc/pam.d/sddm.bak-$(date +%Y%m%d)"
  # direkt nach pam_selinux_permit, vor password-auth
  sed -i "/pam_selinux_permit.so/a $REGEL" /etc/pam.d/sddm
  ok "Regel in /etc/pam.d/sddm eingefügt (Backup daneben)"
else
  ok "Regel schon da"
fi

info "04 – Hyprland-Config (root, unveränderbar)"
install -d -o "$GAST" -g "$GAST" -m 755 "$GH/.config" "$GH/.config/systemd" "$GH/.config/systemd/user"
[ -d "$GH/.config/hypr" ] && chattr -i "$GH/.config/hypr" "$GH/.config/hypr/hyprland.lua" 2>/dev/null || true
install -d -o root -g root -m 755 "$GH/.config/hypr"
install -o root -g root -m 644 "$REPO/system/gast/hyprland.lua" "$GH/.config/hypr/hyprland.lua"
install -o root -g root -m 644 "$REPO/system/gast/hyprland-session.target" "$GH/.config/systemd/user/hyprland-session.target"
# +i: auch der Besitzer von ~/.config kann den Ordner nicht umbenennen oder löschen
chattr +i "$GH/.config/hypr/hyprland.lua" "$GH/.config/hypr"
lsattr -d "$GH/.config/hypr" | grep -q -- '-i-' && ok "hypr/ + hyprland.lua: root, chattr +i"

if runuser -u "$GAST" -- Hyprland --verify-config -c "$GH/.config/hypr/hyprland.lua" 2>&1 | grep -q "^config ok"; then   # nicht als root: Hyprland verweigert root
  ok "Gast-Config: config ok"
else
  die "Gast-Config hat Fehler"
fi

info "04 fertig – Test: in SDDM das Gast-Symbol unten rechts"
