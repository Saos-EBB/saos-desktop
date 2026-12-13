#!/usr/bin/env bash
# Phase 01 – Basis: snapper, Netz, Bluetooth, Audio, Schriften. Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

info "01 – snapper"
require_pkgs snapper btrfs-progs
if ! snapper list-configs | grep -q '^root '; then
  [ "$(findmnt -no FSTYPE /)" = btrfs ] || die "/ ist kein btrfs"
  snapper -c root create-config /
  ok "snapper-Config root für / angelegt"
else
  ok "snapper-Config root existiert"
fi
# Nur Nummern-Cleanup, keine stündlichen Timeline-Snapshots
snapper -c root set-config TIMELINE_CREATE=no NUMBER_LIMIT=20 NUMBER_LIMIT_IMPORTANT=10
systemctl enable --now snapper-cleanup.timer >/dev/null
snap "clean-minimal"

info "01 – Netz, Bluetooth, Strom"
require_pkgs NetworkManager NetworkManager-wifi bluez linux-firmware power-profiles-daemon
systemctl enable --now NetworkManager bluetooth power-profiles-daemon >/dev/null
ok "NetworkManager, bluetooth, power-profiles-daemon aktiv"

info "01 – Audio"
require_pkgs pipewire wireplumber pipewire-pulseaudio
# User-Units sind per Preset an; laufen erst mit einer Sitzung
systemctl --global is-enabled pipewire.socket wireplumber.service >/dev/null \
  && ok "pipewire/wireplumber für alle User aktiviert" \
  || warn "pipewire/wireplumber nicht global aktiviert"

info "01 – Grafik + Schriften"
require_pkgs mesa-dri-drivers mesa-vulkan-drivers jetbrains-mono-fonts \
  google-noto-sans-runic-fonts google-noto-sans-ogham-fonts google-noto-sans-cjk-fonts
fc-list | grep -qi 'JetBrains Mono' && ok "JetBrains Mono in fontconfig" || warn "JetBrains Mono fehlt in fc-list"

info "01 – kein GNOME/KDE"
for p in gnome-shell plasma-workspace; do
  rpm -q "$p" >/dev/null 2>&1 && die "$p ist installiert – gehört nicht aufs System"
done
ok "kein GNOME, kein KDE"

info "01 fertig"
