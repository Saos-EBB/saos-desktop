# Entscheidungen

Ergänzt `HANDOFF-fedora45-setup.md`. Neueste oben.

## 2026-12-13

- **Kacheln/Skripte übernehmen:** alles aus der Liste außer Wetter/Windy (inkl. `apps/windy-skin`, `saos-windy`) und `saos-frost`. swaybg kommt mit (Wallpaper). fuzzel, mako und waybar kommen nicht mit (Leiste + Benachrichtigungen macht Quickshell). Meta+Space bleibt frei.
- **Neue Sammelkachel NET + BT + VOL + BAT** als eigene Quickshell-Kachel, neu gebaut (alte Version in keinem Repo/Branch gefunden). Einzelkacheln bleiben zusätzlich.
- **Login-User heißt `USER`**, nicht `USER` wie im Handoff (uid 1000, wheel, Anzeigename „Saos-Gone“). Home bleibt `/home/USER`. Überall, wo der Handoff den User meint (SDDM, PAM, Sessions), wird `USER` eingesetzt.
- **snapper** nur für `/` (Config `root`), keine Timeline-Snapshots, nur Nummern-Cleanup (20 normale, 10 wichtige). `/home` liegt in eigenem Subvolume und bleibt bei Rollbacks unberührt. Kein `ALLOW_USERS`: wer Snapshots ändern darf, kann damit `/` ändern → bleibt root.
- **kmscon entfernt** (Phase 01): hielt die GPU fest, Hyprland stürzte mit „Could not take device /dev/dri/card1: busy“ ab. Konsolen jetzt per agetty.
- **Phasen laufen per `sudo ./install.sh <nr>`**; vor jeder Phase Snapshot `vor-phase-<nr>`.
- **power-profiles-daemon** statt tuned-ppd: ist installiert, BAT-Kachel nutzt `powerprofilesctl`.
- **gh** (Fedora-Repo) in packages.txt: GitHub-Login, private Repos `saos-desktop`, `hyperland-tiles-` klonen. Alter SSH-Key nicht im Backup gefunden.
- **Battle.net entfällt**, **Ollama entfällt**. llama.cpp installiert Saos selbst nach dem Hyprland-Setup.
- **Gast abmelden:** Meta+Shift+Esc → zurück zu SDDM.
- **Tastenbelegung:** `~/Schreibtisch/Shortcuts.txt` existiert nicht mehr (und beschrieb laut STATUS.md noch KDE). Quelle ist `saos-desktop/dotfiles/hypr/.config/hypr/hyprland.lua`.

- **Phase 02:** Skripte aus `saos-desktop` (neuere Kopien) + `pinkflash`, `saos-docker` aus `hyperland-tiles-`. Umgefärbt per Token-Tabelle. `docker` → `podman` in `saos-docker`, `saos-ports-tile`. `saos-timer` fragt in einem kleinen kitty-Fenster statt fuzzel.
- **Leiste = Quickshell** (`dotfiles/quickshell`): Arbeitsflächen, Uhr, TIMER/VOL/BT/NET/BAT als Text, Klick = Einzelkachel, Rechtsklick/Meta+# = Sammelkachel. Benachrichtigungen ebenfalls in Quickshell (ersetzt mako).
- **Ring in Quickshell nachgebaut** (`Ring.qml`): der alte `saos-ring` brauchte python3-gobject, GTK3 und gtk-layer-shell. `saos-ring` ruft jetzt nur `qs ipc call ring toggle`.
- **Sammelkachel = Liste der System-Kacheln** (NET BT VOL BAT) als Knöpfe; Knopf ersetzt die Liste durch die Kachel, Esc zurück.
- **Animationen in Hyprland aus** (Handoff: keine unnötigen Animationen).
- **Tasten neu:** Meta+Z = Emacs, Meta+N = mc (kitty), Meta+# = Sammelkachel (statt VOL-Kachel). Entfernt: Meta+Space (fuzzel), Meta+W (Windy), Meta+G (Frost), Meta+Shift+S (KDE-Monitor), Meta+I (IntelliJ, nicht installiert).
- **Versionlock** auf alles aus dem Hyprland-COPR samt Bibliotheken (hyprlang, hyprutils, aquamarine …), damit nichts auseinanderläuft. Update bewusst: `sudo dnf versionlock delete <pkg>`.
- **Graffiti-Schriften** per Sparse-Checkout von `SAOS.ME/fonts` nach `~/.local/share/fonts/saos/graffiti`; `*.ttf/*.otf` stehen in `.gitignore`.
- **YT/YT lokal** laden ihre Apps weiter aus `~/dev/saos-desktop/apps` (Repo bleibt geklont).

## Fremdquellen

| Quelle | Wofür | Warum |
|---|---|---|
| RPM Fusion free + nonfree | ffmpeg (volle Codecs), Steam | Fedora liefert nur ffmpeg-free, Steam gibt's nur dort |
| COPR `sdegler/hyprland` | hyprland 0.57.2, hyprlock, hypridle, hyprpolkitagent, hyprlang, xdg-desktop-portal-hyprland | aktuelles Hyprland ≥ 0.55 mit Lua-Config für F45 |
| Brave-RPM-Repo | brave-browser | offizielle Quelle, kein Flatpak |
| mise (offizieller Installer, `~/.local/bin`) | Node LTS | statt nvm |
