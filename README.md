# hyperland-new

Das komplette SAOS-Desktop-Setup für Fedora 45 + Hyprland an einem Ort: Theme, Leiste, Kacheln, Dotfiles, Systemdateien und die Installation.
Seit 16.12.2026 aufgegangen hierin: `saos-desktop` und `hyperland-tiles-` (beide nur noch auf GitHub, Doku unter `docs/history/`).

## Wo was liegt

| Ordner | Inhalt | Wie es live geht |
|---|---|---|
| `dotfiles/<paket>/` | Konfig je Programm (hypr, quickshell, bin = alle Kacheln/Skripte, cava, kitty, emacs, zed, llama, systemd, portal, mime, keys, brave, bash) | per **stow** nach `~` verlinkt (`--no-folding --ignore=__pycache__`, siehe `lib/user.sh`) |
| `apps/yt-skin/` | Brave-Erweiterung der YT-Kachel (Meta+Y) | in `brave://extensions` „Entpackt laden“; fester `key` im Manifest → ID hängt nicht am Pfad |
| `apps/yt-lokal/` | Player für geladene Tracks (Meta+Shift+Y) | `saos-ytl` öffnet ihn; die Skripte finden `apps/` relativ zum Repo |
| `system/` | SDDM-Theme, udev, logind, Brave-Policies + Theme, Gast | per Phase nach `/etc` bzw. `/usr/share` **kopiert** |
| `phases/`, `install.sh`, `lib/` | Installation in Phasen: `sudo ./install.sh <nr>` | – |
| `bootstrap.sh` | Teil 1 auf frischem Fedora (Pakete, Quellen, mise, Claude Code, Repos klonen) | aus dem Klon starten |
| `docs/decisions.md` | Entscheidungen, neueste oben | – |

Plan/Herkunft: `HANDOFF-fedora45-setup.md`, `START-PROMPT-claude-code.md`.

## Neu aufsetzen

```bash
sudo dnf install -y git gh && gh auth login
gh repo clone Saos-EBB/hyperland-new ~/dev/hyperland-new
bash ~/dev/hyperland-new/bootstrap.sh
```

## Eigene Repos, auf die das Setup zeigt

Bleiben eigenständig, `bootstrap.sh` klont sie nach `~/dev`:
`agent-tile` (Super+A), `local-tile` (Meta+Q), `update.logs` (Meta+X/C), `oskalizer` (Meta+O), `Qwen-sandbox-setup` (Meta+V).

## Dotfiles nach Änderung neu verlinken

```bash
cd ~/dev/hyperland-new && stow --no-folding --ignore=__pycache__ -d dotfiles -t ~ -R <paket>
```
