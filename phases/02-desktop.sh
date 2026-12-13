#!/usr/bin/env bash
# Phase 02 – Desktop: Hyprland (gepinnt), hyprlock, hypridle, Quickshell, Dotfiles. Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

info "02 – Pakete"
require_pkgs dnf5-plugins hyprland xdg-desktop-portal-hyprland hyprlock hypridle \
  hyprpolkitagent hyprsunset quickshell kitty wl-clipboard grim slurp brightnessctl \
  swaybg ImageMagick wf-recorder playerctl libnotify jq socat cava python3 \
  python3-psutil pipewire-utils pulseaudio-utils stow

info "02 – Hyprland festpinnen"
# Alles aus dem COPR zusammen pinnen, sonst passen hyprlang/Portal nicht mehr zu Hyprland
for p in hyprland hyprlang hyprutils hyprgraphics hyprcursor aquamarine \
         xdg-desktop-portal-hyprland hyprlock hypridle hyprsunset hyprpolkitagent; do
  rpm -q "$p" >/dev/null 2>&1 || continue
  if dnf versionlock list 2>/dev/null | grep -qE "(^|name: )$p(-[0-9]|$)"; then
    ok "$p schon gepinnt"
  else
    dnf versionlock add "$p" >/dev/null && ok "$p gepinnt ($(rpm -q --qf '%{VERSION}' "$p"))"
  fi
done

info "02 – Dotfiles (als $SETUP_USER)"
if [ -x "$REPO/phases/02-user.sh" ]; then
  sudo -u "$SETUP_USER" -H bash "$REPO/phases/02-user.sh"
else
  warn "02-user.sh fehlt noch – Dotfiles übersprungen"
fi

info "02 fertig"
