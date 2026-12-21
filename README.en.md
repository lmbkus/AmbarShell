# Ambar

[Español](README.md) · [Setup and recovery](docs/README.md) · [SDDM](docs/sddm.md)

My Arch Linux desktop, built with Hyprland and Quickshell. I use Grid for tiling. Three windows give me one large pane on the left and two stacked on the right. A fourth window turns that into a 2 × 2 grid.

![Desktop with the calendar open](media/overview.jpg)

I use the clock for playback, volume and the calendar. CAVA disappears when playback pauses. **Super + P** opens the wallpaper picker. The desktop can follow the colors of the selected image.

## Side panels

The left edge opens a scratchpad and drawing canvas. The right edge shows processes and startup apps. Both follow the active palette.

![Qt preview of the scratchpad with the bridge wallpaper](media/notepad.png)

Closing the panel keeps your text in memory. Copy it before restarting the shell.

## Installation

On an up-to-date Arch system, review the [packages](packages.txt) and [installer](install.py) first. Run as your regular user.

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
bash install.sh --files-only
```

A full installation replaces your Hyprland configuration. Read the [upgrade and recovery instructions](docs/README.md) if you already use Ambar.

| Keys | Action |
| --- | --- |
| Super + D | Applications |
| Super + , | Settings |
| Super + Tab | Cycle layouts |
| Super + Alt + ← | Notepad and Paint |
| Super + Alt + → | Activity |
| Super + Y | Player |
| Super + F7 | Calendar |
| Super + X | Lock session |

[All shortcuts](ambar/shortcuts.txt) · [Changes](CHANGELOG.md) · [Credits](CREDITS.md)
