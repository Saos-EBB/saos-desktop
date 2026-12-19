🇬🇧 English · [🇩🇪 Deutsch](README.de.md)

# saos-desktop

My Linux desktop as code: Fedora 45 + Hyprland, configured in Lua, with my own Quickshell bar, about 50 self-written tools and "tiles", and an installer in phases that rebuilds the whole machine from a fresh minimal install.

<!-- SCREENSHOT: full desktop with the red/pink/purple/blue bar, one tile open (e.g. Meta+V), lockscreen clock as a second image -->

> Reference setup, not a one-click installer for other people. It targets my hardware (ThinkPad with AMD CPU, Razer keyboard, two specific external monitors) and changes files in `/etc`. Read before you run.

- **Why:** Ready-made rices and distro defaults never fit how I work, and every reinstall cost me days of tweaks. I wanted a machine that I can rebuild from one repo and where I understand every part.
- **What I built:** The whole desktop in one repo: Hyprland config in Lua, dotfiles linked with stow, a Quickshell bar, keyboard-driven status tiles (network, battery, volume, ports, downloads, logs, local LLM agents), a GTK4 file manager that also serves as the open/save dialog for all apps, an Emacs config with own modules, a Brave extension, an SDDM theme, and install phases `01`–`06` with a btrfs snapshot before each one.
- **The hard part:** Switching power profiles silently did nothing. I traced it down to the kernel: power-profiles-daemon writes `cpufreq/policy*/boost`, the kernel answers `EINVAL`, and the daemon aborts the whole switch. Instead of a workaround script I start the daemon without its `amd_pstate` driver via a systemd drop-in (`system/power-profiles/`), so it switches the ACPI platform profile, and the battery tile now shows the error instead of staying quiet. Second place: my own FileChooser portal, so every app opens `saos-files` instead of the white GTK dialog.
- **Next:** Screenshots for this README, and moving the remaining fixed paths (`/home/USER` placeholders, see below) into the installer.

Built with Claude Code as a helper. I decide, review and test.

## How I work with it

Everything is on the keyboard, `Meta` is the main key. A cheat sheet for all bindings opens with `Meta+´` (`dotfiles/keys/`).

| Keys | What |
|---|---|
| `Meta+Enter`, `Meta+B`, `Meta+Z`, `Meta+Shift+Z` | terminal (kitty), browser (Brave), Zed, Emacs |
| `Meta+1…5`, `Meta+E` | workspaces, jump to an empty one |
| `Meta+#` | system picker: NET, BT, VOL, BAT, DATA tiles |
| `Meta+S`, `Meta+^` | system monitor, open ports |
| `Meta+V` | local agents: sandbox, workflows, running agents |
| `Meta+X` / `Meta+C` | security / tech update logs |
| `Meta+Shift+Space` | ring menu over all tiles |
| `Meta+F9…F12` | picture modes reading / video / gaming, day → grey → night |
| `Meta+Esc` | lock screen (clock changes font on every lock) |

A tile is one small window per job, opened by a key. The tiles share one helper (`saos-tile-lib`) and use only the Python standard library or Bash.

## Features

- **Hyprland in Lua** (`dotfiles/hypr`): bindings, monitor handling (lid closed + external monitor → external only), picture modes, guest session with its own locked-down config.
- **Tiles** (`dotfiles/bin/.local/bin/saos-*-tile`): NET, BAT, VOL, BT, PORTS, DATA, SYS, KBD, LOGS, timer, todos and more.
- **Agent monitor** (`saos-agenten-daten`, `saos-v-tile`): reads local Claude Code session files read-only and shows running agents, tokens and workflows. Comes with synthetic fixtures in `testdaten/` and a check script (`testdaten/agenten/pruefen.sh`). The file `sessions/1111.0123abcd.key` there is a dummy, not a secret.
- **Quickshell bar** (`dotfiles/quickshell`): clock, status, notifications, volume and timer overlays.
- **Lock screen and theme:** hyprlock clock, audio visualizer (cava), SDDM theme, one colour gradient (red, pink, purple, blue) across bar, terminal, Zed, Emacs and tiles.
- **saos-files:** GTK4 file manager with mouse, drag and drop, preview, delete only to trash, and its own FileChooser portal.
- **Emacs** (`dotfiles/emacs`): own key map, LSP for several languages, format on save, local code completion (FIM) through llama.cpp.
- **YT tile** (`apps/yt-skin`, `apps/yt-lokal`): Brave extension plus native-messaging host for a minimal YouTube view and a local player. The `key` in `manifest.json` is the extension's public key (fixed extension ID), not a secret.
- **Installer:** `install.sh` runs the phases in order, takes a snapper snapshot before each one and stops on error.
- **Security:** guest user without password but with a locked password hash (no console, `su` or SSH login), immutable guest config, Brave policies, trash instead of delete.

## Tech stack

Lua (Hyprland), Python 3 (tiles, standard library), Bash (installer, tools), QML (Quickshell, SDDM), Emacs Lisp, JavaScript (Brave extension), GTK4. Fedora 45, Hyprland, stow, snapper/btrfs, Podman, llama.cpp.

## Quick start

On a fresh Fedora 45 (minimal install):

```bash
sudo dnf install -y git gh && gh auth login
gh repo clone Saos-EBB/saos-desktop ~/dev/saos-desktop
bash ~/dev/saos-desktop/bootstrap.sh       # packages, sources, mise, own repos
cd ~/dev/saos-desktop && sudo ./install.sh  # all phases, or: sudo ./install.sh 01 02
```

Re-link dotfiles after a change:

```bash
stow --no-folding --ignore=__pycache__ -d dotfiles -t ~ -R <package>
```

Notes:
- Needs a btrfs root (snapper).
- Two files contain the placeholder `/home/USER` and need your home path: `dotfiles/mime/.local/share/applications/saos-files.desktop` and `dotfiles/brave/.config/BraveSoftware/Brave-Browser/NativeMessagingHosts/dev.saos.bass.json`.
- `bootstrap.sh` also clones some of my own repos; some of them are private.
- The graffiti fonts of the lock-screen clock come from a private project and are not included (personal-use licence). Without them the clock falls back to JetBrains Mono.

## Project layout

| Path | Content |
|---|---|
| `dotfiles/<package>/` | per-program config, linked with stow |
| `dotfiles/bin/.local/bin/` | all tiles and scripts |
| `apps/` | Brave extension and local player |
| `system/` | SDDM theme, udev, logind, power profiles, Brave policies, guest config |
| `phases/`, `install.sh`, `lib/` | installer in phases |
| `testdaten/` | synthetic fixtures for the agent monitor |
| `docs/decisions.md` | decisions, newest first (German) |

## License

MIT, see [`LICENSE`](LICENSE). Packages and fonts are only referenced by name and keep their own licences.
