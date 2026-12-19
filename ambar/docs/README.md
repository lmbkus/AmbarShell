[ambar](../README.en.md) · [Español](es/README.md)

# ambar handbook

**New here?** [Get the files](install.md#get-the-files), [review the changes](install.md#files-and-backups) and [choose an installation path](install.md#choose-one-installation-path). Already have the desktop packages? Try a [temporary installation](install.md#practice-run) before applying anything to your account.

## Start here

| What you have | Next step |
| --- | --- |
| A source archive or Git checkout | [Prepare the project](install.md#get-the-files) |
| A working Arch system without Hyprland | [Full package setup](install.md#a-full-package-setup) · [Package guide](dependencies.md) |
| Hyprland and Quickshell installed | [Dotfiles only](install.md#b-dotfiles-only) |
| Two Ambar folders | [Check which settings stay active](install.md#two-managed-installations) |
| A graphical login with a flower background | [SDDM preview, setup and removal](sddm.md) |
| A desktop that just started | [First login checklist](install.md#first-login-checklist) |
| A missing bar or a failed login | [Restart the shell](install.md#restart-the-shell-or-reload-the-layout) · [Roll back](install.md#roll-back) |

## Use the desktop

[Voice notes](desktop.md#voice-notes) · [Session controls](desktop.md#session-controls) · [Individual colors](customize.md#details) · [Fastfetch](apps.md#fastfetch)

| Goal | Guide |
| --- | --- |
| Start a session and restore a snapshot | [Installation and recovery](install.md) |
| Open the clock, control music and find a notification | [Daily use](desktop.md) |
| Capture a window, record a region or save system sound | [Recording](desktop.md#screen-recording) · [Screenshots](desktop.md#screenshots) |
| Keep a main window beside a stack of terminals | [Tiling and workspaces](tiling.md) |
| Find a binding, gesture or mouse action | [Keyboard and mouse](shortcuts.md) |
| Use the Bash menu, Kitty, Neovim, Dolphin and Wi-Fi | [Applications](apps.md) |
| Control what gets displayed, saved or shared | [Privacy and local files](privacy.md) |
| Recover a missing bar, fix floating windows or diagnose failed captures | [Troubleshooting](troubleshooting.md) |

## Customize and develop

| Goal | Guide |
| --- | --- |
| Change the desktop with a live preview | [Nine settings pages](customize.md) |
| Look up a value, unit or default | [Preferences](preferences.md) |
| Explore 64 color schemes | [Palettes](palettes.md) |
| Make a palette or edit an application template | [Wallpapers and colors](themes.md) |
| Run an action from a terminal or use Quickshell IPC | [Commands](commands.md) |
| Follow startup, status updates and recording events | [Architecture](architecture.md) |
| Run tests and reproduce desktop behavior | [Test plan](testing.md) · [Contribution guide](../CONTRIBUTING.md) |
| See which tests actually ran | [Release checks](releases/1.0.0-checks.md) |
| Check what ships in this release | [Release notes](releases/1.0.0.md) · [Changelog](../CHANGELOG.md) |

## Reading the examples

- **Super** means the Windows key. A plus joins keys held together. In Neovim, **Space then w** means two consecutive keystrokes.
- Commands beginning with `bash install.sh` run from the source directory. Session commands run as the desktop user inside Hyprland.
- Paths use the default XDG locations. The [storage map](privacy.md#storage-map) explains overrides.
- Publish the project root with its README, installer, docs and tests. Keep the installed copy and generated theme private.

## References

[Hyprland](https://wiki.hypr.land/configuring/core/) · [Mako](https://man.archlinux.org/man/makoctl.1.en) · [Fastfetch colors](https://github.com/fastfetch-cli/fastfetch/wiki/Color-Format-Specification) · [SDDM on Arch](https://wiki.archlinux.org/title/SDDM)

[Noctalia](https://docs.noctalia.dev/noctalia/control-center/shortcuts/) and [Caelestia](https://github.com/caelestia-dots/shell) served as references for quick controls.

[Return to the project](../README.en.md) · [Maintainer](https://github.com/lmbkus)
