# Entscheidungen

Ergänzt `HANDOFF-fedora45-setup.md`. Neueste oben.

## 2026-12-13

- **Kacheln/Skripte übernehmen:** alles aus der Liste außer Wetter/Windy (inkl. `apps/windy-skin`, `saos-windy`) und `saos-frost`. swaybg kommt mit (Wallpaper). fuzzel, mako und waybar kommen nicht mit (Leiste + Benachrichtigungen macht Quickshell). Meta+Space bleibt frei.
- **Neue Sammelkachel NET + BT + VOL + BAT** als eigene Quickshell-Kachel, neu gebaut (alte Version in keinem Repo/Branch gefunden). Einzelkacheln bleiben zusätzlich.
- **Login-User heißt `USER`**, nicht `USER` wie im Handoff (uid 1000, wheel, Anzeigename „Saos-Gone“). Home bleibt `/home/USER`. Überall, wo der Handoff den User meint (SDDM, PAM, Sessions), wird `USER` eingesetzt.
- **snapper** nur für `/` (Config `root`), keine Timeline-Snapshots, nur Nummern-Cleanup (20 normale, 10 wichtige). `/home` liegt in eigenem Subvolume und bleibt bei Rollbacks unberührt. Kein `ALLOW_USERS`: wer Snapshots ändern darf, kann damit `/` ändern → bleibt root.
- **Phasen laufen per `sudo ./install.sh <nr>`**; vor jeder Phase Snapshot `vor-phase-<nr>`.
- **power-profiles-daemon** statt tuned-ppd: ist installiert, BAT-Kachel nutzt `powerprofilesctl`.
- **gh** (Fedora-Repo) in packages.txt: GitHub-Login, private Repos `saos-desktop`, `hyperland-tiles-` klonen. Alter SSH-Key nicht im Backup gefunden.
- **Battle.net entfällt**, **Ollama entfällt**. llama.cpp installiert Saos selbst nach dem Hyprland-Setup.
- **Gast abmelden:** Meta+Shift+Esc → zurück zu SDDM.
- **Tastenbelegung:** `~/Schreibtisch/Shortcuts.txt` existiert nicht mehr (und beschrieb laut STATUS.md noch KDE). Quelle ist `saos-desktop/dotfiles/hypr/.config/hypr/hyprland.lua`.

## Fremdquellen

| Quelle | Wofür | Warum |
|---|---|---|
| RPM Fusion free + nonfree | ffmpeg (volle Codecs), Steam | Fedora liefert nur ffmpeg-free, Steam gibt's nur dort |
| COPR `sdegler/hyprland` | hyprland 0.57.2, hyprlock, hypridle, hyprpolkitagent, hyprlang, xdg-desktop-portal-hyprland | aktuelles Hyprland ≥ 0.55 mit Lua-Config für F45 |
| Brave-RPM-Repo | brave-browser | offizielle Quelle, kein Flatpak |
| mise (offizieller Installer, `~/.local/bin`) | Node LTS | statt nvm |
