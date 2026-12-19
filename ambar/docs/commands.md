[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/commands.md)

# Commands and IPC

Use the installed controller from a terminal inside Hyprland. The examples assume Bash. Define this helper for the current shell.

```bash
base="${XDG_CONFIG_HOME:-$HOME/.config}/ambar"
ambarctl() {
    python3 "$base/control.py" "$@"
}
```

Run `ambarctl help` for the shortcut picker. The `ambar` function in the Bash prompt prints a system summary. `ambarctl` is just the local helper defined above. The standalone equivalent for any action is `python3 "$base/control.py" ACTION`.

## Examples

Run each example separately. Some actions open a menu or toggle a setting.

```bash
ambarctl settings
ambarctl volume 35
ambarctl light 50
ambarctl choose "$base/bridge.webp"
ambarctl session
```

The controller takes one action and its arguments. Enclose paths containing spaces in quotes. Many actions launch a separate process, so a successful return alone cannot tell you whether the application opened. Unknown actions exit with an error.

## Shell and navigation

| Action | Result |
| --- | --- |
| `center` | Toggle the notch using the configured start page, or close the open Inbox |
| `overview`, `player`, `gallery`, `system` | Toggle a specific inline page |
| `inbox` | Toggle the right notification panel |
| `settings` | Open or close the settings editor |
| `bar` | Toggle bar visibility and close the open panels |
| `actions`, `help` | Choose a desktop action or search the shortcut list |
| `layout` | Cycle the current workspace layout through the Lua helper |
| `switch` | Choose a mapped window on a numbered workspace |
| `privacy` | Toggle the private IP label in the bar and System |
| `battery` | Send the current battery status as a notification |
| `timer` | Choose a focus duration. This action waits in the foreground when run from a terminal |

## Applications and folders

| Action | Result |
| --- | --- |
| `term`, `rescue` | Open Kitty or Foot |
| `edit`, `config` | Open Neovim or edit the installed Hyprland Lua file |
| `notes`, `monitor` | Open `~/notes.md` or btop in regular Kitty windows |
| `project`, `session` | Pick a project for Kitty alone or Neovim plus Kitty |
| `apps`, `run` | Launch Rofi in desktop or command mode |
| `browser`, `files` | Launch Firefox or open Dolphin at home |
| `audio-input`, `audio-output` | Choose a default microphone or output through pactl |
| `network`, `audio` | Open the Wi-Fi picker or volume mixer |
| `folder`, `captures`, `recordings` | Create if needed and open the wallpaper, screenshot or recording folder |

## Wallpaper, media and hardware

| Action | Result |
| --- | --- |
| `next`, `previous`, `random` | Choose another wallpaper from the library |
| `reset` | Restore the Bridge wallpaper. Saved settings remain in effect |
| `choose` followed by an absolute path | Apply one of the bundled files or a supported file in `~/Pictures/Wallpapers` |
| `play`, `prev-track`, `next-track` | Toggle playback, go back or skip using playerctl |
| `volume` followed by an integer | Set output volume in percent, clamped to 0–100 |
| `up`, `down` | Change output volume in five-point steps |
| `mute`, `mic` | Toggle mute on the default output or input |
| `light` followed by an integer | Set backlight in percent, clamped to 3–100 |
| `brighter`, `darker` | Request a relative 5% brightness change |

## Capture, clipboard and notifications

| Action | Result |
| --- | --- |
| `screen`, `window`, `region` | Capture the desktop, focused window rectangle or selected area to PNG and clipboard |
| `pick-color` | Pick a screen color and copy it |
| `record` | Start the recording picker or stop a current recording. The starting process stays alive during capture |
| `voice` | Toggle a microphone recording. The start process stays alive until stopped |
| `voice-notes` | Open the folder of saved FLAC or Opus clips |
| `clear-notices` | Remove active and recent notifications without a prompt. The panel asks first |
| `record-stop` | Ask the active Ambar recorder to stop. Wait for the save message |
| `paste` | Request clipboard consent or copy a history entry to the clipboard. Paste manually in the destination |
| `clear` | Confirm, stop the clipboard watchers and clear their history |
| `quiet` | Toggle Mako's do-not-disturb mode |
| `open-note` followed by an ID | Invoke a live notification's default action |
| `dismiss-note` followed by an ID | Dismiss that live notification |
| `dismiss-all`, `restore-note` | Dismiss all active notifications or restore the most recent one |

Notification IDs are positive decimal values up to ten digits. Get live IDs with `makoctl list`. Its output can include private messages.

## Session actions

| Action | Result |
| --- | --- |
| `start` | Session initialization. Hyprland calls this once at startup |
| `restart` | Stop the configured Quickshell instance and start it with a fresh log |
| `reload` | Reload Hyprland and refresh the shell's layout and wallpaper data |
| `lock` | Request recording stop and start Hyprlock if absent |
| `logout` | Ask for confirmation before exiting Hyprland |
| `awake` | Toggle idle inhibition in the visible shell |
| `session-confirm` | Internal action from the session overlay. It accepts lock, logout, reboot or poweroff without a second prompt |
| `power` | Open the session overlay. Choose Lock, Log out, Restart or Shut down. Esc cancels. Exiting and system power actions ask for confirmation |

Save work before using session actions. For a recording, stop it and verify the result first.

## Quickshell IPC

Use this lower-level interface when the shell is already running. The target in [shell.qml](../ambar/ui/shell.qml) is `ambar`.

```bash
quickshell -p "$base/ui/shell.qml" ipc call ambar toggle 0
quickshell -p "$base/ui/shell.qml" ipc call ambar refresh status
```

| Method | Arguments | Effect |
| --- | --- | --- |
| `toggle` | Integer page | 0 Overview, 1 Player, 2 Wallpapers, 3 System, 4 Inbox, 5 configured start page |
| `settings` | None | Toggle the editor |
| `session` | Integer selection | Open the power menu at Lock (0) or Log out (1) |
| `awake` | None | Toggle Keep awake |
| `bar` | None | Toggle the bar |
| `refresh` | `status`, `light` or `volume` | Request a context refresh or show hardware feedback |
| `layout` | Integer workspace ID, then label | Update the cached layout label and ask Hyprland for workspace data |
| `wallpaper` | None | Reread the active theme while keeping cached layouts |
| `reset` | None | Clear cached layout labels and refresh workspaces and theme |

The controller's internal `layout NAME ID` form reports a change already made in Lua. Its IPC call reverses those arguments to `layout ID LABEL`. To actually switch layouts, use `ambarctl layout` without arguments. IPC `reset` refreshes data. The controller's `reset` action applies Bridge.

## Inspect local state

```bash
python3 "$base/status.py" | python3 -m json.tool
```

This prints the current system sample and appearance. It can include host, user, local address and private paths. Review it locally. For the stream protocol or gallery output, see [architecture](architecture.md#status-and-cpu-use).

[Controller source](../ambar/control.py) · [Shortcuts](shortcuts.md) · [Storage and privacy](privacy.md)
