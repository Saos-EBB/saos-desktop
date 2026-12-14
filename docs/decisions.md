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

- **Phase 02b – Hintergrund:** `saos-anim` (Python, ein kitten panel je Monitor, Hintergrund-Ebene, 10 fps, nur geänderte Zellen werden geschrieben). Meta+W = nächste (rain matrix/hex/kanji/runen/ogham, tetris, clock), Meta+Shift+W = aus. Uhr als Quickshell-Fenster (`Uhr.qml`), Schriftliste aus `saos-lock` (eine Quelle).
- **Visualizer:** cava-Verlauf blau → pink, 20 fps statt 30 (kitty-Panel lag bei 30 fps mit Ton bei 5 % CPU).
- **saos-pause:** friert kitty-Panel **und alle Nachfahren** ein (cava/python laufen in eigener Terminal-Sitzung, ein Signal an kittys Prozessgruppe reicht nicht). Gemessen: Vollbild → alle Prozesse Status T, 0 % CPU.
- **Sperrbildschirm: Visualizer statt EKG (Saos, 13.12.2026):** EKG (`saos-lockpuls`) war zu unruhig/hässlich → entfernt. Stattdessen der alte `saos-lockviz` (cava raw → Blockbalken → hyprlock-Label unten), neu mit Zeilen-Farbverlauf blau → pink per Pango. Ohne Ton leer. Weicht vom Handoff ab (dort: Lock-Visualizer nicht übernehmen, EKG neu).
- **CPU gemessen (13.12.2026, 10 s top):** Regen kitty 1,9 % + python 0,6 %; Tetris python 1,9 % + kitty 0,6 %; Visualizer ohne Ton cava 0,6–1,4 %, mit Ton (30 fps) kitty 5,1 % → auf 20 fps gesenkt, Nachmessung offen.

- **Phase 03 – SDDM:** Login-Bildschirm unter Weston-Kiosk (`sddm-wayland-generic`), Tastatur `de` über `/etc/sddm/weston.ini`. Theme `saos` (`system/sddm-theme/saos`): Raster in QML gezeichnet (kein Bild, kein Lesen aus /home), Passwortfeld für den zuletzt angemeldeten Nicht-Gast, Gast-Symbol nur wenn das Konto existiert. Session ist immer `hyprland.desktop` – welche Config gilt, entscheidet das Home des Users. Standard-Ziel `graphical.target`.

- **Phase 04 – Gast ohne Passwort, sicherste Variante:** Fedora hat in `system-auth`/`password-auth` überall `pam_unix nullok` – ein leeres Passwort würde also auch Konsole und `su` öffnen. Deshalb: Passwort von `gast` **gesperrt** (`passwd -l`), und nur `/etc/pam.d/sddm` bekommt vor `password-auth` die Regel `auth sufficient pam_succeed_if.so user = gast`. Ergebnis: Gast kommt nur über den SDDM-Login rein, nicht über TTY, su oder SSH (sshd: PermitEmptyPasswords ohnehin aus). Backup `/etc/pam.d/sddm.bak-*`.
- **Gast-Config** `/home/gast/.config/hypr/hyprland.lua`: root-eigen, 644, Ordner und Datei `chattr +i` (sonst könnte der Gast als Besitzer von `~/.config` den Ordner umbenennen). Nur Brave im Vollbild (startet nach Schließen neu), Lautstärke, Medientasten, Meta+Shift+Esc = Abmelden (→ SDDM). Kein hypridle (Sperren ohne Passwort sinnlos).

- **Phase 05 – Dev:** Emacs-Config aus `emacs-config.zip` unverändert nach `dotfiles/emacs` (stow → `~/.config/emacs`). Tree-sitter-Grammatiken für typescript/tsx/html/css/json bringt Fedora als `libtree-sitter-*` mit – das Skript baut nur, was fehlt. `docker`/`docker-compose` als Alias auf podman in `~/.bashrc.d/saos.sh`. Brave-Policies root-eigen unter `/etc/brave/policies/managed/`.
- **Offen, wartet auf Saos (Stick-Plan):** alter SSH-/GPG-Schlüssel, Claude-Skills/Memory aus dem Backup, `.env`-Dateien, llama.cpp + Modelle (Saos nach dem Setup).
- **Phase 05b:** mimeapps.list als Dotfile (Video/Audio → mpv, Bilder → imv, PDF/Web → Brave, Ordner → mc in kitty über `saos-mc.desktop`). **chafa-Vorschau in mc weggelassen:** kitty kann kein Sixel, und mc zeichnet seinen Viewer selbst neu – Enter → imv reicht (Handoff: „wenn es hakt: weglassen“).
- **install.sh** sortiert Phasen mit `LC_ALL=C` (05 vor 05b), `*-user.sh` laufen nur innerhalb ihrer Phase. Phase 02b hat kein eigenes Skript: alles steckt in den Dotfiles aus Phase 02.

- **Phase 06 – Paketabgleich:** `packages-basis.txt` = was der Installer (Minimal Install, dnf-Transaktion 1) mitbringt, zählt nicht als Abweichung. Später dazugekommen und jetzt in packages.txt: `curl`, `ffmpeg`, `rpmfusion-*-release`. **mplayer entfernt** (per Hand installiert, mpv reicht). Pakete der Keep-Liste werden per `dnf mark user` markiert, damit `autoremove` sie nicht als bloße Abhängigkeit entfernt.
- **Von den Sticks übernommen (13.12.2026):** `saos-desktop` Commit 06b20b4 aus `nachtrag.tar` (Fast-Forward), Timer-Sounds → `~/.local/share/sounds`, YT-Tracks → `~/Musik/YT`. Offen: Oskalizer (Programm + Sprachmodell), Schlüssel/KeePass/.env.

- **Spiele (13.12.2026):** Archive nach `~/Spiele` entpackt (BlackOps + `blackops-prefix`, Skate-3-ISO). **Skate 3 Recomp v2.1.1 nativ für Linux** (github.com/mchughalex/skate3recomp, BSD-3) statt der alten Windows-Version über Proton; liegt in `~/Spiele/skate3recomp` (das Spiel entpackt seine Dateien neben das Programm, deshalb nicht /opt). Spielstand aus dem alten Proton-Prefix nach `saves/` (Portable-Saves laut README). SK3-Kachel startet die native Version, `SKATE3_INSTALL_ISO` zeigt auf das ISO. **wine** in packages.txt für BlackOps.

- **Brave dunkel + Theme:** `gsettings … color-scheme prefer-dark` (über xdg-desktop-portal-gtk: Brave und Webseiten mit `prefers-color-scheme` werden dunkel). Theme `system/brave-theme` (Neufärbung des alten saos-desktop/brave-theme auf die Tokens), einmalig von Hand als entpackte Erweiterung laden – Chromium-Builds laden `--load-extension` nicht mehr zuverlässig.
- **YT-Kachel:** Erweiterung `~/dev/saos-desktop/apps/yt-skin` muss entpackt geladen sein (sonst nur robots.txt). Ihre ID hängt am Pfad: neu `kggppckbieinelbkkijcmcbioimakjpp` (sha256 des Pfads, gegen die alte ID unter /home/OLDUSER geprüft). `dotfiles/brave/…/NativeMessagingHosts/dev.saos.bass.json` zeigt auf `/home/USER/.local/bin/saos-bass-host`.

- **Auswahlkachel statt Quickshell-Sammelkachel (Saos, 13.12.2026):** `saos-sammel-tile` (kitty, wie die alten Kacheln) listet NET BT VOL BAT; Auswahl startet die **originale** Kachel mit allen Funktionen im selben Fenster, q → zurück zur Auswahl. Meta+# und Rechtsklick auf die Leiste. Die Quickshell-Sammelkachel ist entfernt.
- **Design-Check (Subagent):** Blur kam global aus agent-tile/agents.lua → in hyprland.lua nach dem Laden wieder aus. yt-skin/yt-lokal (saos-desktop, lokaler Commit), saos-sys-tile (Farben, eckige Rahmen), saos-logs-tile, saos-docker auf Tokens. ⚠ in saos-logs-tile bleibt nur als Eingabe-Marker der update.logs-Dateien. agent-tile/local-tile auf SAOS-Design umgestellt (lokale Commits in beiden Repos): deckend statt Glas, kein globaler Blur mehr aus agents.lua, Ecken 0, keine Schatten/Animationen, JetBrains Mono, WM-Abstand 0; Statusfarben grün/orange/rot bleiben (Bedeutung). Build in Phase 05 (npm + Electron-Download von Hand + electron-rebuild), dafür tmux + gcc-c++ in packages.txt.

- **BlackOps:** `saos-blackops` startet immer `~/Spiele/BlackOps/run.sh -dev` (alter Starter, Pfade auf ~/Spiele, Auflösung vom aktiven Monitor; Backup run.sh.bak5-fedora): Konsole + Cheats F1/F3/F4/F6/F7, Maps per `vstr <map>`. Cheat-Anzeige (cheat_hud.py + MangoHud) braucht python3-evdev und Gruppe input – nicht eingerichtet. Controller nativ über `-pad` (XInput, Einstellungen in `main/pad.cfg`, kein AntiMicroX/Flatpak nötig). Vorher: `WINEPREFIX=~/Spiele/blackops-prefix` (Prefix vom alten System, win64, keine Verweise auf /home/OLDUSER). Windows-User im Prefix heißt `USER`; `drive_c/users/USER` ist ein Link darauf, damit Wine unter dem neuen Login dieselben Einstellungen findet. Log: `~/.local/state/saos/blackops.log`.

- **Emacs-Autocomplete (C-'):** `lisp/saos-fim.el` (eingebaut: url, json, Overlays) fragt `llama-server /infill` auf 127.0.0.1:8012, Vorschlag grau, TAB übernimmt. C-' startet/stoppt den User-Dienst `llama-fim.service` → `saos-llama-fim` (Qwen2.5-Coder 1.5B aus `~/.local/share/llama-models/fim`, Parameter wie das alte Zed-Setup). llama-server wird in `~/.local/opt/llama.cpp/current/` oder im PATH gesucht – **funktioniert erst, wenn Saos llama.cpp installiert hat.**

- **llama.cpp:** offizielles Release `llama-b13171-bin-ubuntu-vulkan-x64` (GitHub ggml-org/llama.cpp, sha256 40233e45…08b0) nach `~/.local/opt/llama.cpp/b13171`, `current` → b13171 – wie das alte Setup. Nicht das Fedora-Paket `llama-cpp`: das ist für ROCm/HIP gebaut (+5 GB ROCm), und die iGPU gfx90c wird von ROCm nicht unterstützt → nur CPU. Vulkan läuft über Mesa RADV. Braucht `openssl3-libs` (Ubuntu-Build linkt libssl.so.3). Gemessen (Qwen2.5-Coder 1.5B Q8): GPU pp 367 / tg 23 t/s, nur CPU 249 / 20 t/s; Autocomplete-Antwort ~1,1 s.

- **llama-router (:8090) für local-tile:** `llama-router.service` (Dotfile, kein Autostart; local-tile startet ihn), Presets `~/.config/llama.cpp/router-presets.ini` (nur `[*] ctx-size = 16384`; alter gpt-oss-Eintrag raus – Modell nicht mehr vorhanden, Pfad zeigte auf /home/OLDUSER). Höchstens 1 Modell, nach 300 s frei. Gemessen: Nimble 9B Q8 lädt ~10 s, ~4,6 t/s. Der Unterordner `fim/` erscheint im Router als Modell „fim“ – harmlos.

- **Akku schonen (Saos, 13.12.2026):** Leiste zeigt BAT relativ zur Ladegrenze (80 % echt = 100), BAT-Kachel den echten Wert. Ladegrenze 75–80 % per udev-Regel `system/udev/90-saos-akku.rules` (Phase 01). Stand vorher: 203 Zyklen, energy_full 51,5 Wh bei 50,5 Wh Design (≈102 %). Einmal voll laden: end_threshold auf 100 schreiben (bis Neustart).

- **Immer an (Saos, 13.12.2026, wie altes System):** logind-Drop-in `system/logind/10-immer-an.conf` (Deckel, Standby-/Ruhezustand-Tasten, Leerlauf = ignore) + sleep/suspend/hibernate/hybrid-sleep/suspend-then-hibernate.target maskiert (Phase 01). Deckel zu ohne externen Monitor → hyprland.lua macht eDP per dpms dunkel, Deckel auf → wieder an. hypridle sperrt weiterhin nach 10 min (sperren ≠ schlafen).

- **dsh (local-tile):** `@deepseek-ai/dsh@0.2.2-rc.5` global über mise-npm (13.12.2026). npm hat die Installations-Skripte von dsh-subprocess-local, koffi, node-pty und protobufjs nicht ausgeführt (allow-scripts) – falls dsh beim Start an nativen Modulen scheitert, dort ansetzen. Profil `~/.dsh/profiles/web/cordis.patch.yml` (lokale Modelle über Router :8090) fehlt noch, vermutlich im verschlüsselten old-backup.

- **DATA-Kachel (14.12.2026):** `saos-data-tile` (Python, nur Standardbibliothek) als 5. Eintrag in der Auswahl von Meta+# (auch `saos-tile data`). Zeigt jede Sekunde laufende Downloads (curl, wget, aria2c, yt-dlp, git clone/fetch/pull, pip/npm install, rclone, podman pull, `llama download` …), Brave-Downloads (`*.crdownload`, nur Anzeige) und Übertragungen auf/von externen Geräten (jeder eigene Prozess mit offener Datei auf USB/removable/SD/`/run/media`/gvfs oder dem Gerät selbst) mit Rate, Menge und – bei Kopien über die Lese-Position der Quelldatei – %/Restzeit; dazu Lese-/Schreibrate je externem Gerät (`/proc/diskstats`) und Dirty+Writeback. Pause/Weiter/Kill per SIGSTOP/SIGCONT/SIGTERM(+SIGKILL nach 3 s) auf den ganzen Prozessbaum, nur eigener User; Browser und Sitzungsprozesse sind geschützt. Kein root, keine neuen Pakete. Gesamtgröße bei Downloads ist ohne Mitlesen der Tool-Ausgabe nicht ermittelbar → nur Menge + Rate. SYSTEM-Auswahl dafür 420×330 statt 420×270.

## Fremdquellen

| Quelle | Wofür | Warum |
|---|---|---|
| RPM Fusion free + nonfree | ffmpeg (volle Codecs), Steam | Fedora liefert nur ffmpeg-free, Steam gibt's nur dort |
| COPR `sdegler/hyprland` | hyprland 0.57.2, hyprlock, hypridle, hyprpolkitagent, hyprlang, xdg-desktop-portal-hyprland | aktuelles Hyprland ≥ 0.55 mit Lua-Config für F45 |
| Brave-RPM-Repo | brave-browser | offizielle Quelle, kein Flatpak |
| mise (offizieller Installer, `~/.local/bin`) | Node LTS | statt nvm |

- **Backups eingespielt (13.12.2026):** `photo-backup` (Fotos/Videos, 1106 Dateien, 13,7 GB) in einen **gocryptfs-Tresor**: verschlüsselt in `~/private/vault.crypt`, entsperrt unter `~/Tresor` (`gocryptfs ~/private/vault.crypt ~/Tresor`, sperren: `fusermount3 -u ~/Tresor`). Aus `old-backup-2026-12-12.7z` alle 54 Git-Repos (+ restliches `dev/`) nach `~/dev`; vorhandene Repos (agent-tile, local-tile, saos-desktop, SAOS.ME, hyperland-tiles-) waren neuer und blieben unangetastet. Ungesicherte Änderungen aus dem alten saos-desktop als `~/dev/_patches/saos-desktop-uncommitted-aus-backup.patch`. Danach hat Claude das old-backup **versehentlich gelöscht**: gemeint war nur das photo-backup, und eine externe Kopie gibt es nicht mehr. Verloren ist alles außer den Repos (u. a. Videos/kevscan, Assets cc0, Schreibtisch, docs/lektüre, alte Configs). Das photo-backup wurde nach der Prüfung gelöscht.
