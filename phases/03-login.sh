#!/usr/bin/env bash
# Phase 03 – Login: SDDM (Wayland/Weston) mit eigenem Theme "saos". Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

info "03 – Pakete"
require_pkgs sddm sddm-wayland-generic

info "03 – Theme + Config"
install -d -m 755 /usr/share/sddm/themes/saos
install -m 644 "$REPO"/system/sddm-theme/saos/* /usr/share/sddm/themes/saos/
install -d -m 755 /etc/sddm.conf.d /etc/sddm
install -m 644 "$REPO/system/sddm/saos.conf"  /etc/sddm.conf.d/saos.conf
install -m 644 "$REPO/system/sddm/weston.ini" /etc/sddm/weston.ini
ok "Theme saos, /etc/sddm.conf.d/saos.conf, /etc/sddm/weston.ini"

info "03 – Beim Booten SDDM starten"
systemctl enable sddm.service >/dev/null
systemctl set-default graphical.target >/dev/null
ok "sddm aktiviert, Standard-Ziel graphical.target (wirkt nach Neustart)"

info "03 fertig"
