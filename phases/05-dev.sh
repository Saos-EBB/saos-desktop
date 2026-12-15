#!/usr/bin/env bash
# Phase 05 – Dev: Podman, Brave-Policies, Emacs, mise/Node. Idempotent.
source "$(dirname "$0")/../lib/common.sh"
need_root

info "05 – Pakete"
require_pkgs podman podman-compose brave-browser emacs git openssh-clients gnupg2 gh \
  clang-tools-extra java-25-openjdk-devel ruff   # Emacs: C/C++, Java, Python

info "05 – Brave-Policies (gelten für alle User)"
install -d -m 755 /etc/brave/policies/managed
install -o root -g root -m 644 "$REPO/system/brave/debloat.json" /etc/brave/policies/managed/debloat.json
ok "/etc/brave/policies/managed/debloat.json (Prüfen: brave://policy)"

info "05 – User-Teil (als $SETUP_USER)"
sudo -u "$SETUP_USER" -H bash "$REPO/phases/05-user.sh"

info "05 fertig"
