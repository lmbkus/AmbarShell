<h1 align="center">ambar</h1>
<p align="center">An Arch Linux desktop built with Hyprland and Quickshell by <a href="https://github.com/lmbkus">@lmbkus</a>.</p>
<p align="center"><a href="README.md">Español</a> · <strong>English</strong></p>

[![The notch open over the city wallpaper](media/overview.jpg)](media/ambar.mp4)

<p align="center"><a href="media/ambar.mp4">Video · 24 s</a> · <a href="docs/install.md">Installation</a> · <a href="docs/shortcuts.md">Shortcuts</a> · <a href="docs/README.md">Handbook</a> · <a href="docs/troubleshooting.md">Troubleshooting</a></p>

Your first window opens on the left. The rest stack on the right. Click the clock to control music, record a voice note or change the wallpaper without moving your windows. Each workspace can use its own layout.

| [Individual colors](docs/customize.md) | [Voice notes](docs/desktop.md#voice-notes) |
| :---: | :---: |
| ![Seven color controls in Details](media/details.jpg) | ![A voice recording in the notch](media/voice.jpg) |
| [**Session menu**](docs/desktop.md#session-controls) | [**SDDM login**](docs/sddm.md) |
| ![Lock, log out, restart and shut down](media/session.jpg) | ![Password field against the red flowers](media/login.jpg) |

The images and video show the QML components with sample data. [See what was tested for this release](docs/releases/1.0.0-checks.md).

## Installation

The reference setup for 1.0.0 uses Hyprland 0.57.2 with Lua configuration and Quickshell 0.3.2. The bar and panels run on the primary display. The initial keyboard layout is US.

> [!IMPORTANT]
> Back up personal files and check that you can sign in at a text console. The installer manages `~/.config/hypr/hyprland.lua` and `~/.config/ambar/` and integrates with several applications. Review [the affected files](docs/install.md#files-and-backups) before proceeding.

Use **Code → Download ZIP** or clone with Git. Open the directory containing `install.sh`. Run the installer under your regular account without `sudo`. Save your work and sign out of Hyprland before applying changes.

| Desktop packages already installed | Missing packages on an up-to-date Arch system |
| --- | --- |
| Run `bash install.sh --check`. If the plan looks right, run `bash install.sh --files-only`. | Review [the package list](docs/dependencies.md) and run `bash install.sh --packages`. Pacman requests permission to install the packages. |

Keep the **Backup** path. Select Hyprland at login or run `start-hyprland` from a text console. The [SDDM theme](docs/sddm.md) has its own optional setup.

## First steps

**Super** is the Windows key. Search all shortcuts with **Super + F1**.

| Action | Shortcut |
| --- | --- |
| Open Kitty, the app launcher or Dolphin | Super + Enter · Super + D · Super + O |
| Open the notch or notification drawer | Super + Shift + A · Super + Shift + N |
| Cycle through Master, Dwindle and Monocle | Super + Tab |
| Choose a wallpaper or restore Bridge | Super + P · Super + Ctrl + P |
| Start or save a voice note | Super + Alt + V |
| Open the voice notes folder | Super + Alt + Shift + V |
| Record a screen or region, then stop recording | Super + Shift + R · Super + Alt + R |
| Lock or open the session menu | Super + X · Super + Escape |

### Give the focused window a solid border

Open **Settings** with **Super + comma** and press **9**. In **Details**, enter the same value, such as `#bc94ff`, in **Focused border** and **Gradient end**. Save with **Ctrl + S**. To follow the palette again, select **A** in both fields and save.

Press **8** to pick one of [64 palettes](docs/palettes.md) or follow your wallpaper. [Dolphin and Fastfetch](docs/apps.md) use the palette too. Custom border colors persist across wallpaper changes.

### Save a note and clear notifications

Select **Overview → Voice**, speak and press **Save**. Find the file in `~/Music/Voice Notes/`. Choose FLAC or Opus in **Settings → Recording**. To remove active and recent alerts, open **Inbox → Clear all → Confirm**. **Dismiss** keeps the history.

## Restore your previous setup

Outside Hyprland, check your snapshot with `cat "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/backup"`. If it is the right one, run the following as your regular user.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

Packages, preferences and recordings remain on disk. [Recovery walkthrough](docs/install.md#roll-back) · [Restore SDDM](docs/sddm.md#5-restore-the-previous-selection)

## More information

[Handbook](docs/README.md) · [Privacy](docs/privacy.md) · [Commands](docs/commands.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)
