[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/install.md)

# Install Ambar on Arch Linux

Ambar sets up a desktop for your account on an existing Arch Linux system. It leaves partitioning, boot, firmware, display manager selection and network service activation to you.

[Get the files](#get-the-files) · [Practice run](#practice-run) · [Install](#choose-one-installation-path) · [First login](#start-the-desktop) · [Restore](#roll-back)

## Before you start

- Use your regular account. The full installation needs internet access and permission to run Pacman through sudo. Run the installer itself without sudo.
- The reference setup uses Hyprland 0.57.2 with Lua and Quickshell 0.3.2. The installer checks your local compositor. Ambar targets one primary screen with scale 1. Other screens get the wallpaper.
- Check that you can sign in from a text console. Save custom files separately, especially any changes in `~/.config/ambar`. Read [the file list](#files-and-backups).
- If you are running Hyprland, save your work and sign out before applying changes. You can prepare the source and preview your plan first. A TTY is a text login screen. Try **Ctrl + Alt + F3** and sign in as the same user. Switching consoles alone leaves your graphical session running.

## Get the files

In the repository, choose **Code → Download ZIP**, extract the archive and open the folder containing `install.sh`. Keep the source outside `~/.config`. If you have a tar archive named `ambar-github.tar.gz` in `~/Downloads`, you can extract it to a fresh directory instead.

```bash
mkdir -p "$HOME/Projects" &&
  work=$(mktemp -d "$HOME/Projects/ambar-XXXXXX") &&
  tar -xzf "$HOME/Downloads/ambar-github.tar.gz" -C "$work" &&
  cd "$work/ambar" &&
  pwd
```

### From Git

Copy the HTTPS clone URL from **Code → HTTPS**. The following commands prompt for that URL and use Git to create a new checkout. Use a free destination and keep the printed path for your next login.

```bash
read -r -p 'HTTPS URL > ' repo &&
  mkdir -p "$HOME/Projects" &&
  git clone -- "$repo" "$HOME/Projects/ambar" &&
  cd "$HOME/Projects/ambar" &&
  pwd
```

### Check your location

Run these commands in the project directory. If you opened a new terminal, use `cd` with the path you saved above.

```bash
cat VERSION
ls install.sh install.py packages.txt hyprland.lua ambar/ui/shell.qml
```

For this release, expect `1.0.0` and all five files. If a file is missing, check the directory before running the installer.

## Practice run

**Optional, for machines with desktop dependencies already available.** Run this from the project root. It exercises the files-only installation under a temporary home and separate XDG directories. It runs the actual Hyprland configuration validator, restores three sample files and removes the test directory. It skips package installation and graphical login.

```bash
python3 tests/simulate.py
```

A successful run prints four `PASS` lines. The last one says `Restored all three sample files byte for byte.` If it reports missing tools, review [the package guide](dependencies.md) or use the full setup below. Your normal dotfiles stay in place during the practice run.

## Choose one installation path

| Your setup | Path |
| --- | --- |
| Arch Linux with the desktop packages still missing | [A. Full package setup](#a-full-package-setup) |
| Hyprland and the required applications are already installed | [B. Dotfiles only](#b-dotfiles-only) |

### A. Full package setup

First review what will be installed. The [package guide](dependencies.md) explains what each entry does.

```bash
cat packages.txt
```

Start with a system and package databases that are already in sync. This runs `sudo pacman -S --needed` with all 54 packages and then installs the dotfiles. It does not refresh databases or request a full operating system upgrade. Review Pacman's proposed changes before accepting. The installer does not enable a network service. If you use standalone iwd, keep your working setup.

```bash
bash install.sh --packages
```

If Pacman stops with an error, the dotfile step does not run. Once Pacman completes, canceling the dotfile prompt leaves the package transaction in place. Continue to [review the plan](#read-the-installation-plan).

### B. Dotfiles only

Run this read-only preview from the project directory.

```bash
bash install.sh --check
```

Look for `Preflight OK`, the planned paths and `Plan only. No files changed.` The check covers required commands, Pillow, source files, syntax, a temporary Hyprland configuration and the planned paths. Missing recording tools trigger a separate warning. If the check fails, stop and read the first error.

After reviewing the plan, run the following from the same directory as the same user. Do not start it with sudo.

```bash
bash install.sh --files-only
```

### Read the installation plan

| Message | Meaning |
| --- | --- |
| `Preserve` | The current destination will be kept in a separate sibling directory. |
| `Move` | The setup selected by the current Hyprland configuration will use the new directory. |
| `Create` | The path was absent when the plan was printed. |
| `Replace` | The installer will update the managed path and snapshot its previous contents. |
| `Install Ambar defaults? [y/N]` | Enter **y** to continue. Press **Enter** to cancel the dotfile step. |
| `Ambar installed. Backup:` | The installation completed. Keep the printed path for recovery. |

The installer asks before replacing an existing managed configuration or Hyprland Lua file. A first install without either of those paths can proceed without a prompt. A preflight message alone does not mean installation has finished. If final Hyprland validation fails, the installer rolls back the affected files.

## Two managed installations

A bundled wallpaper that is no longer present falls back to Bridge. Personal wallpapers stay in your own folder.

If the plan says `Use the setup referenced by Hyprland`, check the displayed source. This setup supplies your wallpaper, preferences, cached images, local state and backup history. Your new shell loads from `~/.config/ambar`.

1. Check that the source is the one you were using. If it looks wrong, answer **n** and inspect your Hyprland startup command.
2. Check each `Preserve` line. Existing destination folders get separate sibling names such as `ambar-preserved-...`. The plan preview shows a wildcard. The actual install shows exact names.
3. Leave these folders in place. Ambar keeps the two sets of settings and clipboard data separate. The snapshot records the preserved folders in `preserved.json` for [rollback](#roll-back).

If a path is a symlink, belongs to a different user or contains an unrecognized configuration, inspect it before continuing. Never delete a configuration folder to get past a name collision.

## Start the desktop

Use the Hyprland session on your login screen. If you normally log in from a TTY, run the following there, outside any graphical session.

```bash
start-hyprland
```

A fresh session runs the startup hook. It starts Quickshell, requests the Hyprpolkit agent and starts Mako and Hypridle if absent. Avoid launching a second bar, wallpaper daemon or notification service alongside Ambar.

### Optional graphical login

The desktop installer leaves the system login manager alone. To preview and install the flower theme, follow the [SDDM walkthrough](sddm.md) after checking the desktop. You can continue starting Hyprland from a console.

## First login checklist

| Try this | Expected result |
| --- | --- |
| **Super + Enter** | Kitty opens. Super is the Windows key. Try **Super + Ctrl + Enter** for Foot if needed. |
| **Super + F1** | Shortcut search opens. |
| On an empty Master workspace, open four Kitty windows | The first terminal stays on the left. Three share the right side. [Recover a floating window](tiling.md#recover-a-floating-window). |
| **Super + Shift + A**, then **Esc** | The clock opens the start page and the bar returns to its original position. |
| **Super + ,**, then **8** | Palette cards appear. Choose one and press **Ctrl + S** to save, or **Esc** to cancel. |
| **Super + Shift + N** | The Inbox opens on the right. |

For independent borders, try **Super + ,** and **9**. Try **Super + Escape** and cancel with **Esc**. [Preview SDDM](sddm.md) only after you have a working way back into your session.

In Kitty, run these checks inside the running session.

```bash
hyprctl configerrors
type ambar-menu
type dolphin
fastfetch
notify-send 'Ambar' 'Desktop ready'
```

Check for configuration errors, confirm Bash recognizes the menu and look for the alert. The default keyboard is **US**. Verify your keyboard layout and a working text login before testing **Super + X** to lock.

### Restart the shell or reload the layout

- **Super + Alt + A** restarts Ambar and replaces its log. Use it for the bar or a stalled panel.
- **Super + Ctrl + R** reloads Hyprland. Use it after editing layout rules or bindings.
- For a missing bar, open a terminal and run `python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" restart`. See [troubleshooting](troubleshooting.md) for log locations.

## Files and backups

These are default locations. The installer uses the corresponding XDG paths and respects `KITTY_CONFIG_DIRECTORY`.

| Path | What changes |
| --- | --- |
| `~/.config/hypr/hyprland.lua` | Hyprland layout, startup and key bindings. The installer validates the resulting file. |
| `~/.config/ambar/` | Managed shell, helpers, presets, wallpapers, generated `active` link and recovery script. |
| `~/.bashrc` | Hook for the prompt, menu and Bash shortcuts. |
| `~/.config/kitty/kitty.conf` | Include for Ambar's terminal settings. |
| `~/.vimrc` and `~/.config/nvim/init.lua` | Editor hooks where eligible. A personal Neovim configuration stays in place. |
| `~/.local/share/applications/` | Ambar Files, Ambar Settings and a themed Dolphin entry where available. Existing unmanaged entries take priority. |
| `~/.local/state/ambar/` | Timestamped backups, preferences, local history and shell log. Keep this directory private. |
| `~/.cache/ambar/cards/` | Wallpaper previews and sampled colors. |

The installer skips symlinked Bash and Kitty files and prints the include for manual use. It refuses a symlinked Hyprland Lua file or Ambar configuration directory. Keep any symlink manager in control of its own paths. See the [storage map](privacy.md#storage-map) for more detail.

## Roll back

If you enabled clipboard history and want to remove it, use **Super + Ctrl + V** in the running session and confirm. Then save your work, exit Hyprland and sign in at a TTY as the same user. Inspect the backup path first.

```bash
base="${XDG_CONFIG_HOME:-$HOME/.config}/ambar"
cat "$base/backup"
```

If the path identifies the snapshot you want, run the installed recovery script.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

Look for `Restored.` and the archive path. The script puts the snapshot back and saves the displaced managed files. Packages, recordings and user state remain on disk. If the first installation started without a Hyprland configuration, restoring it can leave you without an Ambar session. Choose the session you used before installation.

[Desktop guide](desktop.md) · [Troubleshooting](troubleshooting.md) · [Handbook](README.md)
