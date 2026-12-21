# AmbarShell

**Arch Linux · Hyprland · Quickshell**

[Español](README.md) · [Documentation](docs/README.md) · [Keybindings](ambar/shortcuts.txt) · [Demo](ambar/media/ambar.mp4)

![AmbarShell](media/overview.jpg)

AmbarShell is a desktop shell for Hyprland, built with Quickshell.

## Features

- Interactive notch with media, calendar and quick controls.
- Side panels with Notepad, Paint and Activity.
- Grid, Master, Dwindle and Monocle window layouts.
- Dynamic palettes, wallpapers and appearance settings.
- Notification center and system controls.

![Notepad](media/notepad.png)

## Installation

Requires an up-to-date Arch Linux system and Git. **Back up your dotfiles before installing.**

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
bash install.sh --files-only
```

Review the files that will be replaced before confirming. Keep the backup path, sign out and select Hyprland.

## Keybindings

| Action | Shortcut |
| --- | --- |
| Terminal | Super + Enter |
| Applications | Super + D |
| Notch | Super + Shift + A |
| Notepad / Paint | Super + Alt + → |
| Activity | Super + Alt + ← |
| Wallpapers | Super + P |
| Settings | Super + , |
| Help | Super + F1 |

## Documentation

[Installation, upgrades and recovery](docs/README.md) · [Optional SDDM](docs/sddm.md) · [Dependencies](packages.txt)

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Credits](CREDITS.md)
