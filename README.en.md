# AmbarShell

[Español](README.md) · [Demo](ambar/media/ambar.mp4)

Hyprland configuration for Arch Linux with a shell built in Quickshell.

![Desktop](media/overview.jpg)

The notch brings together media playback, the calendar and system controls. The side panels include a scratchpad, Paint and Activity. Window layouts can be switched between Grid, Master, Dwindle and Monocle, and the color palette can follow the wallpaper.

![Scratchpad](media/notepad.png)

## Installation

On an up-to-date Arch Linux system with Git installed:

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
```

The installer replaces the Hyprland configuration and other dotfiles. Back them up and review the list before continuing.

```bash
bash install.sh --files-only
```

Keep the backup path and log back into Hyprland.

## Keybindings

| Keys | Action |
| --- | --- |
| Super + Enter | Terminal |
| Super + D | Applications |
| Super + Shift + A | Notch |
| Super + Tab | Window layout |
| Super + Alt + → | Notepad / Paint |
| Super + Alt + ← | Activity |
| Super + P | Wallpapers |
| Super + , | Settings |
| Super + F1 | Help |

[All keybindings](ambar/shortcuts.txt) · [Setup and recovery](docs/README.md) · [SDDM](docs/sddm.md) · [Dependencies](packages.txt)

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Credits](CREDITS.md)
