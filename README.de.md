[🇬🇧 English](README.md) · 🇩🇪 Deutsch

# saos-desktop

Mein Linux-Desktop als Code: Fedora 45 + Hyprland, konfiguriert in Lua, mit eigener Quickshell-Leiste, rund 50 selbst geschriebenen Werkzeugen und „Kacheln“ und einem Installer in Phasen, der die ganze Maschine nach einer frischen Minimal-Installation wieder aufbaut.

<!-- SCREENSHOT: ganzer Desktop mit der Leiste im Verlauf rot/pink/lila/blau, eine offene Kachel (z. B. Meta+V), Sperrbildschirm-Uhr als zweites Bild -->

> Referenz-Setup, kein Ein-Klick-Installer für andere. Es passt auf meine Hardware (ThinkPad mit AMD-CPU, Razer-Tastatur, zwei bestimmte externe Monitore) und ändert Dateien in `/etc`. Erst lesen, dann starten.

- **Warum:** Fertige Rices und Distro-Standards passten nie zu meiner Arbeitsweise, und jede Neuinstallation hat mich Tage an Anpassungen gekostet. Ich wollte eine Maschine, die ich aus einem Repo neu aufbauen kann und deren Teile ich alle verstehe.
- **Was ich gebaut habe:** Den ganzen Desktop in einem Repo: Hyprland-Config in Lua, Dotfiles per stow, eine Quickshell-Leiste, Status-Kacheln per Tastatur (Netz, Akku, Lautstärke, Ports, Downloads, Logs, lokale LLM-Agenten), einen GTK4-Dateimanager, der auch der Öffnen/Speichern-Dialog aller Apps ist, eine Emacs-Config mit eigenen Modulen, eine Brave-Erweiterung, ein SDDM-Theme und die Installationsphasen `01`–`06` mit btrfs-Snapshot vor jeder Phase.
- **Das Schwierige:** Der Wechsel des Energieprofils tat einfach nichts. Ich habe es bis in den Kernel verfolgt: power-profiles-daemon schreibt `cpufreq/policy*/boost`, der Kernel antwortet mit `EINVAL`, und der Dienst bricht den ganzen Wechsel ab. Statt eines Workaround-Skripts startet der Dienst per systemd-Drop-in ohne seinen `amd_pstate`-Treiber (`system/power-profiles/`), schaltet also das ACPI-Plattformprofil, und die Akku-Kachel zeigt jetzt den Fehler, statt still zu bleiben. Platz zwei: ein eigenes FileChooser-Portal, damit jede App `saos-files` öffnet statt des weißen GTK-Dialogs.
- **Als Nächstes:** Screenshots für dieses README und die restlichen festen Pfade (Platzhalter `/home/USER`, siehe unten) in den Installer verlegen.

Gebaut mit Claude Code als Helfer. Ich entscheide, prüfe und teste.

## So arbeite ich damit

Alles läuft über die Tastatur, `Meta` ist die Haupttaste. Ein Spickzettel für alle Tasten öffnet sich mit `Meta+´` (`dotfiles/keys/`).

| Tasten | Was |
|---|---|
| `Meta+Enter`, `Meta+B`, `Meta+Z`, `Meta+Shift+Z` | Terminal (kitty), Browser (Brave), Zed, Emacs |
| `Meta+1…5`, `Meta+E` | Arbeitsflächen, zur leeren Fläche springen |
| `Meta+#` | System-Auswahl: Kacheln NET, BT, VOL, BAT, DATA |
| `Meta+S`, `Meta+^` | Systemmonitor, offene Ports |
| `Meta+V` | lokale Agenten: Sandbox, Workflows, laufende Agenten |
| `Meta+X` / `Meta+C` | Security- / Tech-Update-Logs |
| `Meta+Shift+Leertaste` | Ring über alle Kacheln |
| `Meta+F9…F12` | Bildmodi Lesen / Video / Gaming, Tag → Grau → Nacht |
| `Meta+Esc` | Bildschirm sperren (die Uhr wechselt bei jedem Sperren die Schrift) |

Eine Kachel ist ein kleines Fenster pro Aufgabe, geöffnet über eine Taste. Die Kacheln teilen sich eine Hilfsdatei (`saos-tile-lib`) und nutzen nur die Python-Standardbibliothek oder Bash.

## Funktionen

- **Hyprland in Lua** (`dotfiles/hypr`): Tastenbelegung, Monitor-Logik (Deckel zu + externer Monitor → nur extern), Bildmodi, Gast-Session mit eigener, abgesicherter Config.
- **Kacheln** (`dotfiles/bin/.local/bin/saos-*-tile`): NET, BAT, VOL, BT, PORTS, DATA, SYS, KBD, LOGS, Timer, Todos und mehr.
- **Agenten-Monitor** (`saos-agenten-daten`, `saos-v-tile`): liest lokale Claude-Code-Sitzungsdateien nur lesend und zeigt laufende Agenten, Tokens und Workflows. Mit synthetischen Testdaten in `testdaten/` und Prüfskript (`testdaten/agenten/pruefen.sh`). Die Datei `sessions/1111.0123abcd.key` dort ist ein Platzhalter, kein Geheimnis.
- **Quickshell-Leiste** (`dotfiles/quickshell`): Uhr, Status, Meldungen, Lautstärke- und Timer-Overlays.
- **Sperrbildschirm und Theme:** hyprlock-Uhr, Audio-Visualizer (cava), SDDM-Theme, ein Farbverlauf (rot, pink, lila, blau) über Leiste, Terminal, Zed, Emacs und Kacheln.
- **saos-files:** GTK4-Dateimanager mit Maus, Drag and Drop, Vorschau, Löschen nur in den Papierkorb und eigenem FileChooser-Portal.
- **Emacs** (`dotfiles/emacs`): eigene Tastenbelegung, LSP für mehrere Sprachen, Formatieren beim Speichern, lokale Code-Vervollständigung (FIM) über llama.cpp.
- **YT-Kachel** (`apps/yt-skin`, `apps/yt-lokal`): Brave-Erweiterung plus Native-Messaging-Host für eine minimale YouTube-Ansicht und einen lokalen Player. Der `key` in `manifest.json` ist der öffentliche Schlüssel der Erweiterung (feste ID), kein Geheimnis.
- **Installer:** `install.sh` führt die Phasen der Reihe nach aus, macht vor jeder einen snapper-Snapshot und stoppt bei Fehlern.
- **Sicherheit:** Gast-User ohne Passwort, aber mit gesperrtem Passwort-Hash (kein Login per Konsole, `su` oder SSH), unveränderliche Gast-Config, Brave-Policies, Papierkorb statt Löschen.

## Tech-Stack

Lua (Hyprland), Python 3 (Kacheln, Standardbibliothek), Bash (Installer, Werkzeuge), QML (Quickshell, SDDM), Emacs Lisp, JavaScript (Brave-Erweiterung), GTK4. Fedora 45, Hyprland, stow, snapper/btrfs, Podman, llama.cpp.

## Schnellstart

Auf einem frischen Fedora 45 (Minimal-Installation):

```bash
sudo dnf install -y git gh && gh auth login
gh repo clone Saos-EBB/saos-desktop ~/dev/saos-desktop
bash ~/dev/saos-desktop/bootstrap.sh       # Pakete, Quellen, mise, eigene Repos
cd ~/dev/saos-desktop && sudo ./install.sh  # alle Phasen, oder: sudo ./install.sh 01 02
```

Dotfiles nach einer Änderung neu verlinken:

```bash
stow --no-folding --ignore=__pycache__ -d dotfiles -t ~ -R <paket>
```

Hinweise:
- Braucht ein btrfs-Root (snapper).
- Zwei Dateien enthalten den Platzhalter `/home/USER` und brauchen deinen Home-Pfad: `dotfiles/mime/.local/share/applications/saos-files.desktop` und `dotfiles/brave/.config/BraveSoftware/Brave-Browser/NativeMessagingHosts/dev.saos.bass.json`.
- `bootstrap.sh` klont auch einige meiner eigenen Repos; manche davon sind privat.
- Die Graffiti-Schriften der Sperrbildschirm-Uhr stammen aus einem privaten Projekt und sind nicht enthalten (Personal-Use-Lizenz). Ohne sie fällt die Uhr auf JetBrains Mono zurück.

## Projektstruktur

| Pfad | Inhalt |
|---|---|
| `dotfiles/<paket>/` | Konfig je Programm, per stow verlinkt |
| `dotfiles/bin/.local/bin/` | alle Kacheln und Skripte |
| `apps/` | Brave-Erweiterung und lokaler Player |
| `system/` | SDDM-Theme, udev, logind, Energieprofile, Brave-Policies, Gast-Config |
| `phases/`, `install.sh`, `lib/` | Installer in Phasen |
| `testdaten/` | synthetische Testdaten für den Agenten-Monitor |
| `docs/decisions.md` | Entscheidungen, neueste oben |

## Lizenz

MIT, siehe [`LICENSE`](LICENSE). Pakete und Schriften werden nur per Name referenziert und behalten ihre eigenen Lizenzen.
