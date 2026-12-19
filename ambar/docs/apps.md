[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/apps.md)

# Applications and terminal workflow

## Bash and Kitty

**Super + Enter** opens Kitty. The default uses JetBrainsMono Nerd Font at 11 pt, 14 px of padding, a beam cursor and 90% background opacity. The tab strip appears at the bottom from the second tab. **Ctrl + Shift + C** copies and **Ctrl + Shift + V** pastes. **Super + Shift + V** opens Ambar's [clipboard picker](desktop.md#clipboard-history).

The [Bash hook](../ambar/prompt.bash) runs in interactive, non-root shells outside the Linux console and dumb terminals. The prompt displays the account, host, directory, Git branch or short revision, and the last nonzero exit status. In a new Kitty window try these one at a time.

```bash
type ambar ambar-menu
ambar
ambar-menu
```

`ambar` prints a short host summary if the name was available when the prompt loaded. Review its output before sharing a screenshot. `ambar-menu` uses the terminal's alternate screen. Arrow keys or lowercase **j/k** move the selection. **Enter** opens it. A number launches that row directly.

| Key | Destination | Key | Destination |
| --- | --- | --- | --- |
| 1 | System | 6 | Music |
| 2 | Notifications | 7 | Toggle Quiet |
| 3 | Wallpapers | 8 | Shortcuts |
| 4 | Dolphin | 9 | Lock screen |
| 5 | Projects | Q or Esc | Quit the menu |
| S | Settings | C | Clipboard |
| W | Wi-Fi | R | Start or stop screen recording |
| V | Start or save a voice note | N | Open voice notes |

**Ctrl + Left** edits the current Readline buffer. Type `ls /var/log` without pressing Enter. Press the shortcut once to prepend `sudo ` and again to remove it. Leading indentation stays in place. The binding changes text only. Review longer commands, pipes and redirects before running them. **Alt + B** normally moves back a word in Bash's Emacs mode.

If Kitty fails, **Super + Ctrl + Enter** opens Foot. To test the menu without a Bash include, run `bash "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/menu.bash"` from an interactive terminal.

## Fastfetch

In a fresh Kitty window run `fastfetch` or `ambar`. The skyline, labels, separators and seven color dots use your saved palette. Use a recent Fastfetch with support for hexadecimal RGB colors (2.42 or newer). Change the palette, save, then run the command again. The output omits the GPU. No automatic startup call runs on each new terminal.

The Bash hook preserves named aliases and functions. Passing flags to `fastfetch` uses the underlying command unchanged. Other shells can use the generated file directly.

```bash
fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/active/fastfetch.jsonc"
```

## Projects and notes

Create `~/Projects` and place each project in a separate directory. The picker includes that root and its immediate non-hidden subdirectories. It also searches existing lowercase `~/projects` and `~/proyectos` roots. Only `~/Projects` is created when none exists.

| Shortcut | What opens |
| --- | --- |
| Super + F4 | A Kitty window in the selected directory |
| Super + F5 | Neovim on the selected directory and a second Kitty there |
| Super + E | Neovim in Kitty |
| Super + F2 | A floating notes window editing `~/notes.md` |
| Super + F3 | A floating btop window |
| Super + Alt + T | A focus timer for 5, 15, 25 or 50 minutes |

The action menu's **Quick notes** and **System monitor** launch regular terminal windows. Their special workspace shortcuts toggle a single floating tool. Focus timers send notifications at the start and end. Quiet mode can hide those popups.

## Neovim and Vim

The bundled [Neovim configuration](../ambar/init.lua) uses built-in features and a themed status line. To try it while keeping an existing configuration, run this command inside the installed session.

```bash
nvim -u "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/init.lua"
```

With an empty buffer, no file argument and a terminal at least 54 columns by 20 lines, the start screen offers **n** for a new file, **e** to browse, **o** to open a path, **r** for recent files and **q** to quit.

| Normal mode | Result |
| --- | --- |
| Space then w | Write the current file |
| Space then e | Open the file explorer |
| Space then o | Start an edit command and enter a path |
| Space then b | List buffers and select one by number or name |
| Space then h | Clear the search highlight |
| Space then t | Open an 11-line terminal split below the editor |

In terminal mode press **Esc** twice to return to normal mode. The Vim integration loads [the colors](../ambar/sunset.vim) without the Neovim mappings. A focus change or cursor pause checks for a new theme.

## Launchers and files

- **Super + D** opens desktop applications, **Super + R** opens a command prompt and **Super + A** lists Ambar actions. **Alt + Tab** filters mapped windows on numbered workspaces.
- **Super + B** opens Firefox. **Super + O** or **Ambar Files** opens Dolphin in the home directory. The launcher supplies a Breeze style, Papirus Dark icons and the active color scheme through the process environment.
- If a running Dolphin instance uses another palette, close its windows and reopen **Ambar Files**. A personal KDE override can take priority over the launcher's defaults. [Manual color schemes](themes.md#application-templates) are available too.

### Check Dolphin from three places

1. Save a new palette and close existing Dolphin windows after any transfers finish.
2. Press **Super + D**, type **Dolphin**, then start the normal desktop entry. Rofi uses Papirus Dark icons. Ambar's user-level Dolphin entry routes file URLs through the same controller as **Super + O**.
3. Open a new Kitty and run `dolphin "$HOME/Pictures"`. In Bash, `type dolphin` should show a function. Existing personal commands are preserved.
4. If only one entry has the right colors, inspect `~/.local/share/applications/org.kde.dolphin.desktop` for `X-Ambar-Managed=true`. The installer preserves personal entries. Check existing KDE overrides in `~/.config/kdeglobals` before changing them. A new Hyprland session supplies `QT_QPA_PLATFORMTHEME=kde`, the generated scheme path, and additional XDG search paths for direct invocations and D-Bus activation. Other Qt/KDE programs in this session may inherit the same style. A running process can retain the old theme. An existing user KDE configuration takes precedence. No global KDE file is overwritten.

## Wi-Fi

Press **Super + I** or click the local address. The menu lists the current connection first, followed by nearby networks ordered by signal strength. Each row includes the device. Use **Refresh networks** to request a scan.

1. Pick the desired row. An open network asks for confirmation. A protected network can reuse a saved profile or prompt for a password.
2. Use **Esc** to cancel a prompt. Select the connected network and choose **Disconnect** to disconnect intentionally.
3. Check the address and prefix in **System**. An association can succeed before the interface receives an IPv4 address.

[connections.py](../ambar/connections.py) prefers an active NetworkManager service and calls `nmcli`. Otherwise it uses an active standalone iwd service through D-Bus. For hidden networks and enterprise authentication, create the profile in your network manager. The installer leaves service activation unchanged.

```bash
systemctl is-active NetworkManager iwd
```

One active service can be enough. If neither is active, configure your chosen backend before trying again. Do not switch services in the middle of a remote session.

## Audio and brightness

Open **Super + Shift + X** for the mixer. Overview controls the default audio sink and backlight. Media keys change volume and brightness in five-point steps. The mute and microphone keys act on the default sink and source respectively. The player page tracks a playing MPRIS client, falling back to the first available client. Seeking depends on the player.

[Desktop tour](desktop.md) · [All commands](commands.md) · [Terminal troubleshooting](troubleshooting.md#common-desktop-issues)
