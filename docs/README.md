# Installing Ambar

[Home](../README.en.md) · [Español](es/README.md) · [SDDM theme](sddm.md)

1. Back up your dotfiles. Check monitor rules, keyboard settings and shortcuts in [hyprland.lua](../hyprland.lua). Use a Lua-capable Hyprland build and Quickshell built against your installed Qt version.
2. Clone the repository as shown in the README. Run `bash install.sh --deps-only` from its root and review the pacman transaction. Skip this step if you have all dependencies.
3. Run `bash install.sh --check`. Review the destinations and resolve any errors before continuing.
4. Run `bash install.sh --files-only` for the complete desktop. Keep the backup path. To retain an existing compatible Ambar Lua configuration, use `bash install.sh --shell-only --check` followed by `bash install.sh --shell-only` instead. Your existing bindings and layouts will remain active.
5. Log out and choose Hyprland, or run `start-hyprland` from a TTY. Try **Super + Enter**, **Super + D** and both edges. Choose a palette with **Super + ,**, save and check the scratchpad color. Restarting Ambar clears its text.
6. If the bar fails, run `hyprctl configerrors` and `qs list`. Inspect the instance with `qs log -i ID`. If the session fails to start, switch to a TTY with **Ctrl + Alt + F3**.

## Recovery

Outside the graphical session, run this as the same user and sign in again.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

Recovery handles user files. Packages and the optional SDDM theme are managed separately.
