# Ambar

**Arch Linux · Hyprland · Quickshell** &nbsp; [Español](README.md) · [Setup guide](docs/README.md) · [Keybindings](ambar/shortcuts.txt)

![Ambar desktop with the calendar open](media/overview.jpg)

On a 1024 × 768 screen, every permanent panel takes up space. I put playback, the calendar and quick controls behind the clock at the top and kept the edges for tools I only need occasionally.

My usual setup is an editor and two terminals. **Grid** keeps the editor on the left and stacks the terminals on the right. Opening a fourth window gives each one a quarter of the screen. **Super + Tab** cycles through Master, Dwindle and Monocle as well.

## Around the desktop

| Action | Shortcut |
| --- | --- |
| Open a terminal or find an app | **Super + Enter** or **Super + D** |
| See what's playing | **Super + Y** |
| Open the calendar | **Super + F7** |
| Jot something down or sketch | **Super + Alt + ←** |
| Check processes and startup apps | **Super + Alt + →** |
| Pick a wallpaper | **Super + P** |
| Choose a palette or adjust window borders | **Super + ,** |
| Look up a shortcut | **Super + F1** |

The scratchpad on the left keeps your text in memory while the shell is running. You can switch to Paint, close the panel and come back to your notes. Use the copy button before signing out if you want to keep them.

[![Scratchpad preview with the Bridge palette](media/notepad.png)](media/notepad.png)

Both panels follow the active palette. Let it change with the wallpaper or pick a fixed palette in Settings. Ambar comes with four backgrounds.

| [Bridge](ambar/bridge.webp) | [Dahlias](ambar/dahlias.webp) | [Ink](ambar/ink.webp) | [Crimson](ambar/crimson.webp) |
| --- | --- | --- | --- |
| ![Bridge at night](ambar/bridge.webp) | ![Red dahlias](ambar/dahlias.webp) | ![Monochrome portrait](ambar/ink.webp) | ![Illustration on red](ambar/crimson.webp) |

## Installing on Arch Linux

**Back up your dotfiles first.** A full install replaces your Hyprland configuration and edits files for Bash, Kitty, Vim and Neovim. If you already use Ambar and want to keep your Lua configuration, follow the [upgrade and recovery guide](docs/README.md).

Start with an up-to-date Arch system and Git installed. Run these commands as your regular user.

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
```

The first installer command installs missing [packages](packages.txt). The second lists the files that would change. Once the check passes and you've reviewed the list, run the installation.

```bash
bash install.sh --files-only
```

Keep the backup path, sign out and select Hyprland. The [floral SDDM theme](docs/sddm.md) is optional and installed separately. Use **Super + X** to lock a running session.

[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Credits](CREDITS.md)
