# AmbarShell

A Hyprland desktop built with Quickshell for Arch Linux. The default profile uses the Ash palette, Alexandre Cabanel’s *The Fallen Angel*, a stacked clock, a calendar and a CAVA audio visualizer.

![AmbarShell desktop](docs/diseno/escritorio.jpg)

## Installation

Run these commands as a regular user with sudo access from a TTY or another desktop session.

```bash
sudo pacman -Syu --needed git
git clone --depth 1 https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash Instalar.sh --packages
```

The installer uses Pacman to install [dependencies](portable/packages.txt). It checks Hyprland and Quickshell, asks for confirmation before replacing an existing Hyprland configuration and creates a backup. Select Hyprland in the login manager or run `start-hyprland` from a TTY.

Press **Super + R** to launch apps, **Super + ,** for settings and **Super + F1** for the full shortcut list. Open the dashboard with **Super + Shift + A**.

[Gallery](README.md#capturas) · [Keyboard shortcuts](fuentes/ambar/shortcuts.txt) · [Credits](CREDITS.md)
