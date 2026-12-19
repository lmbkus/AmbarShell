# ambar

[Español](README.md) · English · [Watch the 24-second demo](ambar/media/ambar.mp4)

These are my Hyprland dotfiles for Arch Linux. I use Quickshell for the bar, the notch and the settings window.

I wanted to keep my editor on one side of the screen and open a couple of terminals on the other without having to move windows around. That’s why **Master** is the default layout. Open the editor first, then the terminals. The editor stays on the left and the terminals stack on the right.

[![The notch open over the Bridge wallpaper](ambar/media/overview.jpg)](ambar/media/ambar.mp4)

The clock does a few things you might not spot at first. Click it to open the notch, middle-click to pause your music or scroll to change the volume. A right-click takes you straight to the wallpaper gallery. Opening the notch leaves your windows in place.

## Colors and wallpapers

Bridge is the default wallpaper. Press **Super + P** to try the other three or drop your own images into `~/Pictures/Wallpapers/`.

| [Bridge](ambar/ambar/bridge.webp) | [Dahlias](ambar/ambar/dahlias.webp) | [Ink](ambar/ambar/ink.webp) | [Crimson](ambar/ambar/crimson.webp) |
| --- | --- | --- | --- |
| ![Bridge at night](ambar/ambar/bridge.webp) | ![Red dahlias](ambar/ambar/dahlias.webp) | ![Black and white portrait](ambar/ambar/ink.webp) | ![Illustration on a red background](ambar/ambar/crimson.webp) |

Colors follow the wallpaper by default. If you’d like to keep the same colors as you switch backgrounds, open Settings with **Super + comma** and pick a [palette](ambar/docs/palettes.md) on page **8**. Kitty, Dolphin and Fastfetch use it too.

Page **9** is for the smaller tweaks. For a solid violet border on the focused window, try `#bc94ff` in both **Focused border** and **Gradient end**. Save with **Ctrl + S**. To go back to the palette, select **A** on each row and save again.

| [Color settings](ambar/docs/customize.md#details) | [Session menu](ambar/docs/desktop.md#session-controls) |
| --- | --- |
| ![Individual colors for borders, the clock and the launcher](ambar/media/details.jpg) | ![Lock, log out, restart and shut down](ambar/media/session.jpg) |

## Installation

This first release, `1.0.0`, uses Hyprland’s Lua configuration. The reference setup is Hyprland 0.57.2 and Quickshell 0.3.2. The bar runs on the primary display and the keyboard layout defaults to `us`.

Back up your dotfiles and make sure you can sign in from a text console first. The installer replaces `~/.config/hypr/hyprland.lua`, manages `~/.config/ambar/` and can change your Bash, Kitty and editor settings. [See which files it touches](ambar/docs/install.md#files-and-backups).

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell/ambar
```

If you already have the dependencies, run `bash install.sh --check` to see the plan. You can also try an install and restore in a temporary directory with `python3 tests/simulate.py`.

When you’re ready, save your work, sign out of Hyprland and return to the directory containing `install.sh` from a text console. Pick **one** command and run it as your regular user.

| I already have the packages | I need some [packages](ambar/packages.txt) and Arch is up to date |
| --- | --- |
| `bash install.sh --files-only` | `bash install.sh --packages` |

Keep the path printed next to **Backup**. Select Hyprland at login or run `start-hyprland` from the console. If something goes wrong, [here’s how to restore your previous setup](ambar/docs/install.md#roll-back).

## Getting around

If you forget a shortcut, **Super + F1** opens a searchable list. Super is the Windows key.

| Shortcut | Action |
| --- | --- |
| Super + Enter | Open Kitty |
| Super + D | Find an app |
| Super + O | Open Dolphin |
| Super + Tab | Cycle through Master, Dwindle and Monocle on this workspace |
| Super + Shift + A | Open or close the notch |
| Super + Shift + N | Check notifications |
| Super + Alt + V | Start or save a voice note |
| Super + Shift + R | Record a screen or region |
| Super + Escape | Open the session menu |

Voice notes go to `~/Music/Voice Notes/`. **Super + Alt + Shift + V** opens that folder.

In the notification drawer, **Dismiss** keeps your history. Choose **Clear all → Confirm** to clear it too.

## Login screen

![The SDDM theme with red dahlias and a dark password field](ambar/media/login.jpg)

I kept the flowers on the login screen so you can switch desktop wallpapers and still see them when you sign in. The SDDM theme is optional and installed separately. [Preview it before enabling it](ambar/docs/sddm.md#2-install-and-preview). To lock an existing session, press **Super + X**.

The screenshots and demo use the QML components with sample data. [What’s been tested and what still needs a live session](ambar/docs/releases/1.0.0-checks.md).

[Handbook](ambar/docs/README.md) · [All shortcuts](ambar/docs/shortcuts.md) · [Troubleshooting](ambar/docs/troubleshooting.md) · [Contributing](ambar/CONTRIBUTING.md) · [Changelog](ambar/CHANGELOG.md) · [@lmbkus](https://github.com/lmbkus)
