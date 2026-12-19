[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/dependencies.md)

# Arch package guide

[packages.txt](../packages.txt) is the input to `bash install.sh --packages`. That route installs the list with `pacman -S --needed` using the local package databases. Start from an up-to-date Arch installation. The groups below explain why each package is included. If you manage packages yourself, a successful preflight only covers the checks listed here.

## What preflight checks

Start with Bash and Python 3. The installer looks for `Hyprland`, `hyprctl`, `quickshell`, `kitty`, `rofi`, `bash`, `hyprlock`, `hypridle` and `mako` on PATH, and the Python module `PIL`. It validates a temporary Lua configuration, checks key source files and syntax, and inspects the target paths. It reports missing `wf-recorder`, `slurp`, `pactl`, `ffprobe`, `ffmpeg` and `fastfetch` separately. These warnings allow installation to continue.

The normal Arch system tools, a user session with D-Bus and systemd, a working graphics stack and the appropriate hardware drivers are assumed. You need sudo for the package transaction. No AUR helper or separate desktop environment is used by the installer.

## Display and session

| Package | Role |
| --- | --- |
| `hyprland` | Compositor, Lua layout rules, key bindings and `hyprctl` |
| `quickshell` | Bar, notch, settings, wallpapers, drawer and IPC |
| `qt6-imageformats` | Extra Qt image decoders for desktop artwork |
| `hyprlock` | Password lock screen using the generated theme |
| `hypridle` | Idle lock and display power timers |
| `hyprpicker` | Screen color picker |
| `hyprpolkitagent` | Graphical authentication prompts in the session |
| `xdg-desktop-portal-hyprland` | Hyprland portal for supported desktop requests such as screen sharing |
| `xdg-desktop-portal-gtk` | General portal support, including file dialogs |
| `xdg-utils` | Desktop helpers for opening files and links |
| `xorg-xwayland` | Compatibility for X11 applications |
| `mesa` | Graphics libraries for supported hardware |
| `mesa-utils` | Optional graphics diagnostics |

## Applications and desktop integration

| Package | Role |
| --- | --- |
| `kitty` | Main terminal, projects, editor and special workspace tools |
| `foot` | Fallback terminal on Super + Ctrl + Enter |
| `rofi` | App launcher, action menu and themed pickers |
| `mako` | Popup service and `makoctl` for the Inbox |
| `libnotify` | `notify-send` for feedback and test messages |
| `fastfetch` | Interactive Bash system summary with palette colors |
| `dolphin` | File manager used by folder shortcuts |
| `breeze` | KDE widget styling |
| `breeze-icons` | KDE icon set |
| `plasma-integration` | KDE integration for Qt applications |
| `kio-extras` | Additional protocols and previews for Dolphin |
| `gvfs` | File access support for applications using GIO |
| `neovim` | Editor, quick notes and project sessions |
| `git` | Repository information in the prompt and project work |
| `firefox` | Browser on Super + B |
| `btop` | Interactive process and system monitor |

## Runtime and connectivity

| Package | Role |
| --- | --- |
| `bash` | Installer wrapper, prompt functions and interactive menu |
| `python` | Installer, status stream and desktop actions |
| `python-pillow` | Wallpaper decoding, thumbnails and palette sampling |
| `python-dbus` | D-Bus bindings for standalone iwd |
| `python-gobject` | GLib event loop for iwd prompts |
| `procps-ng` | `pgrep` and `pkill` for session processes |
| `dbus` | Session environment and service communication |
| `networkmanager` | `nmcli` backend when NetworkManager is active |

If you already use standalone iwd, the picker can talk to that service. The package list does not install iwd or enable a network service. Keep one manager in charge of each interface. See [Wi-Fi](apps.md#wi-fi).

## Sound, capture and clipboard

| Package | Role |
| --- | --- |
| `pipewire` | Media and audio services |
| `pipewire-pulse` | PulseAudio compatibility for microphone input and output monitoring |
| `wireplumber` | Audio routing and `wpctl` |
| `pavucontrol` | Graphical mixer on Super + Shift + X |
| `brightnessctl` | Laptop backlight controls |
| `playerctl` | Media keyboard actions for MPRIS players |
| `wl-clipboard` | `wl-copy` and `wl-paste` for captures and clipboard watchers |
| `cliphist` | Optional numbered clipboard history |
| `grim` | Desktop, region and window screenshots |
| `slurp` | Interactive area selection for images and video |
| `wf-recorder` | Screen or region video capture with libx264 |
| `ffmpeg` | FLAC and Opus microphone capture and `ffprobe` verification of audio and video |
| `libpulse` | `pactl` input, output and monitor discovery |

## Fonts and icons

| Package | Role |
| --- | --- |
| `inter-font` | Panel, notifications and lock screen text |
| `ttf-jetbrains-mono-nerd` | Terminal text and icon glyphs |
| `noto-fonts-emoji` | Emoji fallback |
| `papirus-icon-theme` | Papirus Dark for Dolphin and the application launcher |

Development uses its own [test environment](../CONTRIBUTING.md#run-the-checks). You can run the desktop without the Python Qt test bindings. [Return to installation](install.md)
