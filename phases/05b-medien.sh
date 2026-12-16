#!/usr/bin/env bash
# Phase 05b – Medien, Dateien, Passwörter, Games. Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

info "05b – Pakete"
require_pkgs kitty mc mpv imv chafa keepassxc steam

info "05b – volle Codecs (RPM Fusion ffmpeg statt ffmpeg-free)"
for r in rpmfusion-free rpmfusion-nonfree; do
  dnf repolist --enabled 2>/dev/null | grep -q "^$r " || die "Repo $r nicht aktiv (bootstrap.sh)"
done
if rpm -q ffmpeg-free >/dev/null 2>&1; then
  dnf swap -y ffmpeg-free ffmpeg --allowerasing
fi
rpm -q ffmpeg >/dev/null && ok "ffmpeg aus RPM Fusion"

info "05b – Standard-Apps (als $SETUP_USER)"
sudo -u "$SETUP_USER" -H bash -c 'source "$1/lib/user.sh"; verlinke mime portal; update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true' _ "$REPO"
ok "Video/Audio → mpv, Bilder → imv, PDF/Web → Brave, Ordner → mc"

info "05b fertig"
warn "KeePassXC: neue Datenbank legst du selbst an. Brave-Anbindung: KeePassXC → Einstellungen → Browser-Integration → Brave, dazu die Erweiterung 'KeePassXC-Browser' im Brave-Store."
