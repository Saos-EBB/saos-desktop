#!/usr/bin/env bash
# bootstrap.sh – Neuaufsetzen <host>, Teil 1 (alles ohne Nachdenken)
#
# Läuft EINMAL nach "Fedora 45 Everything → Minimal Install".
# Danach startet Claude Code mit dem Start-Prompt und macht den Rest (Konfiguration).
#
# Läuft aus dem geklonten Repo hyperland-new (als normaler User, NICHT als root):
#   sudo dnf install -y git gh && gh auth login
#   gh repo clone Saos-EBB/hyperland-new ~/dev/hyperland-new
#   bash ~/dev/hyperland-new/bootstrap.sh
#
# Kann gefahrlos mehrfach laufen: was schon da ist, wird übersprungen.
# Fehler brechen nicht ab, sie landen im Log und Claude Code kümmert sich darum.

set -uo pipefail

ZIEL="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # das Repo selbst (~/dev/hyperland-new)
LOG="$ZIEL/bootstrap.log"
FEHLT="$ZIEL/fehlende-pakete.txt"
HYPR_COPR="sdegler/hyprland"   # war auf F44 gepflegt – auf F45 prüft das Script es unten
GITHUB_USER="Saos-EBB"
REPOS=(agent-tile local-tile update.logs oskalizer Qwen-sandbox-setup)   # Live-Abhängigkeiten: Super+A, Meta+Q, Meta+X/C, Meta+O, Meta+V

# ---------- Ausgabe ----------------------------------------------------------
mkdir -p "$ZIEL"
exec > >(tee -a "$LOG") 2>&1
schritt() { printf '\n\033[1;34m== %s\033[0m\n' "$*"; }
ok()      { printf '\033[32m  ✓ %s\033[0m\n' "$*"; }
warn()    { printf '\033[35m  ! %s\033[0m\n' "$*"; WARNUNGEN+=("$*"); }
WARNUNGEN=()

# ---------- 0. Vorprüfung ----------------------------------------------------
schritt "0 – Vorprüfung"
[ "$(id -u)" -ne 0 ] || { echo "Bitte als normaler User starten, nicht als root."; exit 1; }
. /etc/os-release
[ "${ID:-}" = "fedora" ] && [ "${VERSION_ID:-}" = "45" ] || warn "Erwartet Fedora 45, gefunden: ${PRETTY_NAME:-?}"
for f in packages.txt HANDOFF-fedora45-setup.md START-PROMPT-claude-code.md; do
  [ -f "$ZIEL/$f" ] || { echo "Fehlt im Repo: $f"; exit 1; }
done
curl -fsS --max-time 10 https://fedoraproject.org >/dev/null || { echo "Kein Internet."; exit 1; }
ok "User $(whoami), ${PRETTY_NAME:-?}, Internet da"

# sudo einmal fragen und bis zum Ende wach halten
sudo -v || exit 1
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

# ---------- 2. System aktuell + Grundwerkzeuge --------------------------------
schritt "2 – System aktualisieren, Grundwerkzeuge"
sudo dnf upgrade --refresh -y || warn "dnf upgrade hatte Fehler (siehe Log)"
sudo dnf install -y dnf5-plugins git curl unzip || warn "Grundwerkzeuge unvollständig"
ok "fertig"

# ---------- 3. Paketquellen --------------------------------------------------
schritt "3 – Paketquellen: RPM Fusion, Hyprland-COPR, Brave"
if ! rpm -q rpmfusion-free-release rpmfusion-nonfree-release >/dev/null 2>&1; then
  sudo dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm" \
    && ok "RPM Fusion" || warn "RPM Fusion fehlgeschlagen"
else ok "RPM Fusion schon da"; fi

if ! dnf copr list 2>/dev/null | grep -q "$HYPR_COPR"; then
  sudo dnf copr enable -y "$HYPR_COPR" && ok "COPR $HYPR_COPR" \
    || warn "COPR $HYPR_COPR ging nicht – Claude Code soll ein gepflegtes F45-COPR für Hyprland suchen"
else ok "COPR $HYPR_COPR schon da"; fi

if [ ! -f /etc/yum.repos.d/brave-browser.repo ]; then
  sudo dnf config-manager addrepo --from-repofile=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo \
    && ok "Brave-Repo" || warn "Brave-Repo fehlgeschlagen"
else ok "Brave-Repo schon da"; fi

# ---------- 4. Pakete aus packages.txt ---------------------------------------
schritt "4 – Pakete aus packages.txt"
mapfile -t PAKETE < <(grep -vE '^\s*(#|$)' "$ZIEL/packages.txt" | awk '{print $1}')
echo "  ${#PAKETE[@]} Pakete laut Liste"
sudo dnf install -y --skip-unavailable "${PAKETE[@]}" || warn "dnf install hatte Fehler (siehe Log)"

: > "$FEHLT"
for p in "${PAKETE[@]}"; do rpm -q --whatprovides "$p" >/dev/null 2>&1 || echo "$p" >> "$FEHLT"; done
if [ -s "$FEHLT" ]; then warn "$(wc -l < "$FEHLT") Pakete fehlen → $FEHLT (Namen prüfen lassen)"
else ok "alle Pakete installiert"; rm -f "$FEHLT"; fi

# ---------- 5. Volle Codecs --------------------------------------------------
schritt "5 – ffmpeg-free → ffmpeg (RPM Fusion)"
if rpm -q ffmpeg-free >/dev/null 2>&1; then
  sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing && ok "getauscht" || warn "ffmpeg-Tausch fehlgeschlagen"
elif rpm -q ffmpeg >/dev/null 2>&1; then ok "volles ffmpeg schon da"
else
  sudo dnf install -y ffmpeg && ok "ffmpeg installiert" || warn "ffmpeg nicht installiert"
fi

# ---------- 6. mise + Node + Sprachserver ------------------------------------
schritt "6 – mise, Node LTS, Sprachserver"
export PATH="$HOME/.local/bin:$PATH"
command -v mise >/dev/null || curl -fsSL https://mise.run | sh || warn "mise-Installation fehlgeschlagen"
if command -v mise >/dev/null; then
  grep -q 'mise activate bash' "$HOME/.bashrc" 2>/dev/null \
    || echo 'eval "$(~/.local/bin/mise activate bash)"' >> "$HOME/.bashrc"
  mise use -g node@lts && ok "Node $(mise exec -- node --version)" || warn "Node über mise fehlgeschlagen"
  mise exec -- npm install -g typescript typescript-language-server vscode-langservers-extracted \
    && ok "TS- und HTML/CSS-Sprachserver" || warn "npm-Sprachserver fehlgeschlagen"
fi

# ---------- 7. Claude Code ---------------------------------------------------
schritt "7 – Claude Code"
if ! command -v claude >/dev/null; then
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude-Code-Installation fehlgeschlagen"
fi
command -v claude >/dev/null && ok "claude $(claude --version 2>/dev/null)" || warn "claude nicht im PATH"

# ---------- 8. Eigene Repos --------------------------------------------------
schritt "8 – Repos nach ~/dev"
for r in "${REPOS[@]}"; do
  if [ -d "$HOME/dev/$r/.git" ]; then ok "$r schon da"
  else
    gh repo clone "$GITHUB_USER/$r" "$HOME/dev/$r" && ok "$r geklont" \
      || warn "$r nicht geklont (gh auth login? später: gh repo clone $GITHUB_USER/$r ~/dev/$r)"
  fi
done

# ---------- Zusammenfassung + Übergabe ---------------------------------------
schritt "Fertig mit Teil 1"
if [ ${#WARNUNGEN[@]} -gt 0 ]; then
  echo "  Offene Punkte für Claude Code:"
  printf '   - %s\n' "${WARNUNGEN[@]}"
  printf '%s\n' "${WARNUNGEN[@]}" > "$ZIEL/bootstrap-warnungen.txt"
fi
echo
echo "  Log: $LOG"
echo "  Gleich startet Claude Code. Beim ersten Start: Login-Link am Handy öffnen."
echo "  Abbrechen mit Strg+C, später selbst starten: cd $ZIEL && claude"
read -r -p "  Enter zum Starten … " _

cd "$ZIEL" || exit 1
PROMPT="$(cat START-PROMPT-claude-code.md)"
[ -f bootstrap-warnungen.txt ] && PROMPT+=$'\n\n## Offene Punkte aus bootstrap.sh\n'"$(cat bootstrap-warnungen.txt)"
[ -f fehlende-pakete.txt ] && PROMPT+=$'\n\nFehlende Pakete (Namen prüfen, richtige Quelle finden): '"$(tr '\n' ' ' < fehlende-pakete.txt)"
exec claude "$PROMPT"
