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

info "01 – Text-Konsole: agetty statt kmscon"
# kmscon hält /dev/dri/card1 fest → Hyprland/SDDM bekommen keine GPU ("Device or resource busy").
# Nicht in packages.txt, kam mit der Minimal-Installation.
if rpm -q kmscon >/dev/null 2>&1; then
  systemctl disable kmsconvt@tty1.service >/dev/null 2>&1 || true
  rm -f /etc/systemd/system/autovt@.service
  dnf remove -y kmscon
  ok "kmscon entfernt"
fi
systemctl enable getty@tty1.service >/dev/null
[ -e /etc/systemd/system/autovt@.service ] || ln -s /usr/lib/systemd/system/getty@.service /etc/systemd/system/autovt@.service
systemctl daemon-reload
ok "Konsolen laufen über agetty (autovt@ → getty@)"

info "01 – Netz, Bluetooth, Strom"
require_pkgs NetworkManager NetworkManager-wifi bluez linux-firmware power-profiles-daemon
systemctl enable --now NetworkManager bluetooth power-profiles-daemon >/dev/null
ok "NetworkManager, bluetooth, power-profiles-daemon aktiv"

# Akku schonen: Ladegrenze 75–80 % (udev-Regel, wirkt sofort und nach jedem Start)
if [ -w /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then
  install -m 644 "$REPO/system/udev/90-saos-akku.rules" /etc/udev/rules.d/90-saos-akku.rules
  udevadm control --reload
  udevadm trigger --subsystem-match=power_supply --action=change
  ok "Akku lädt nur bis $(cat /sys/class/power_supply/BAT0/charge_control_end_threshold) % (ab $(cat /sys/class/power_supply/BAT0/charge_control_start_threshold) % wieder)"
fi

info "01 – Energieprofile: ppd ohne amd_pstate-Treiber (boost-Schreibfehler, siehe Datei)"
install -d -m 755 /etc/systemd/system/power-profiles-daemon.service.d
install -m 644 "$REPO/system/power-profiles/10-ohne-amd-pstate.conf" /etc/systemd/system/power-profiles-daemon.service.d/10-ohne-amd-pstate.conf
systemctl daemon-reload
systemctl try-restart power-profiles-daemon

info "01 – Immer an (kein Standby, auch nicht bei Deckel zu)"
install -d -m 755 /etc/systemd/logind.conf.d
install -m 644 "$REPO/system/logind/10-immer-an.conf" /etc/systemd/logind.conf.d/10-immer-an.conf
systemctl mask --quiet sleep.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target
# logind liest die Config bei SIGHUP neu – kein Neustart (der würde die Sitzung beenden)
systemctl kill -s HUP systemd-logind
ok "logind ignoriert Deckel/Standby-Tasten, sleep-Targets maskiert"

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
