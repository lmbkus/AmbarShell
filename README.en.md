# AmbarShell

A desktop for Hyprland and Quickshell on Arch Linux. [Español](README.md)

![AmbarShell desktop](docs/diseno/escritorio.jpg)

## Installation on Arch Linux

Start with an installed Arch Linux system, an internet connection, Wayland-compatible graphics drivers and a regular user account with `sudo` access. The installer includes Hyprland, Quickshell and the desktop applications.

### 1. Open a text console

Save your work and log out of any graphical session. Press **Ctrl + Alt + F3** to open a text console (TTY), then enter your username and password. If you are already at a console, continue to step 2.

Run `Instalar.sh` as your regular user. The installer requests administrator privileges when it needs to install packages.

### 2. Download AmbarShell

Update Arch and install Git. Confirm the transaction when Pacman displays the package list.

```bash
sudo pacman -Syu --needed git
```

Clone the repository and enter the project directory.

```bash
cd "$HOME"
git clone --depth 1 https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
```

### 3. Install dependencies

```bash
bash Instalar.sh --deps-only
```

Enter your password if prompted and review the [packages](portable/packages.txt) Pacman will install. Once it finishes, check that Hyprland, Quickshell and the required Qt modules are available.

```bash
bash Instalar.sh --check
```

The check lists the files the installer will create or replace. If it reports an error, resolve it and repeat the check before continuing.

### 4. Install the configuration

```bash
bash Instalar.sh --install
```

If the installer asks `Confirmá el reemplazo de Ambar y Hyprland con respaldo. [s/N]`, type `s` and press **Enter** to approve the replacement. Pressing **Enter** alone cancels the installation.

The installer backs up the affected files, configures the session and adds integration for Bash, Kitty and Vim. It preserves existing Neovim configurations.

Look for `Hyprland config OK` followed by `Ambar instalado. Iniciá una sesión de Hyprland.` Save the backup path printed next to `Respaldo`.

| Default path | Contents |
| --- | --- |
| `~/.config/ambar/` | AmbarShell interface, services and settings |
| `~/.config/hypr/hyprland.lua` | Hyprland configuration and keyboard shortcuts |
| `~/.config/hypr/ambar.local.lua` | Personal settings loaded last by Hyprland when the file exists |
| `~/.local/state/ambar/` | Backups, preferences and logs |

### 5. Choose a keyboard layout (optional)

The session uses the US keyboard layout (`us`). To change it, open the local settings file.

```bash
nvim ~/.config/hypr/ambar.local.lua
```

Press **i** and add this line for a Latin American keyboard. For a keyboard from Spain, replace `latam` with `es`.

```lua
hl.config({ input = { kb_layout = "latam" } })
```

Press **Esc**, type `:wq` and press **Enter** to save and exit.

### 6. Start Hyprland

Run the following command from the text console as your regular user.

```bash
start-hyprland
```

If you use a graphical login manager, you can also select **Hyprland** from the session menu and sign in. AmbarShell starts automatically with Hyprland.

### 7. Check the desktop

Press **Super + Enter** to open Kitty. **Super** is the Windows logo key. Run both commands inside Hyprland.

```bash
hyprctl configerrors
quickshell -p "$HOME/.config/ambar/ui/shell.qml" ipc call ambar health
```

The first command should report no configuration errors. The second returns `ambar-panels` when the interface is ready. If it returns `loading`, wait a few seconds and run it again.

Press **Super + R** to open the launcher, **Super + ,** for Settings and **Super + F1** for the [keyboard shortcuts](fuentes/ambar/shortcuts.txt).

## Graphical login with SDDM (optional)

You can keep starting Hyprland from a text console. To install SDDM and apply the AmbarShell login theme system-wide, run the following commands.

```bash
cd "$HOME/AmbarShell"
bash Instalar.sh --sddm
```

The installer configures the theme. If the machine has no login manager enabled and you want SDDM to start at boot, enable its service.

```bash
sudo systemctl enable sddm.service
```

On the next boot, select **Hyprland** in SDDM and sign in.

## If the bar or panels are missing

Inside Hyprland, press **Super + Alt + A** to restart AmbarShell. If the problem persists, open Kitty with **Super + Enter** and run the diagnostics.

```bash
python3 "$HOME/.config/ambar/diagnostico.py"
```

If Hyprland fails to start, return to the console with **Ctrl + Alt + F3** and check the installed configuration.

```bash
Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"
```

## Uninstall and restore the previous configuration

Log out of Hyprland. From a text console, run these commands using the same account you used during installation.

```bash
cd "$HOME/AmbarShell"
bash Instalar.sh --uninstall
```

This restores the user files backed up before installation. Packages installed by Pacman and the SDDM service enablement remain unchanged.

If you applied the SDDM theme, restore the previous selection from the same directory.

```bash
bash Instalar.sh --restore-sddm
```
