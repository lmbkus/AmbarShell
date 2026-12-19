[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/architecture.md)

# How Ambar runs

Hyprland owns the windows. Quickshell owns the visible panels and wallpaper. Python reads local state, renders templates and runs desktop actions. Bash provides the prompt and terminal menu. The components communicate through Hyprland dispatchers, Quickshell IPC, a line-oriented status stream and generated files.

## Session startup

1. [install.py](../install.py) snapshots managed paths, stages the `ambar` directory, expands the path in `idle.conf`, generates the initial theme and validates the installed Lua file. It writes a backup pointer and a copy of the installer named `restore.py`.
2. [hyprland.lua](../hyprland.lua) resolves the config directory and loads `active/colors.lua` and `active/desktop.lua`. It sets monitor and input defaults, animation curves, layout policies, application rules and bindings.
3. On `hyprland.start` the compositor runs [control.py](../ambar/control.py) with `start`. This exports the Wayland session variables to D-Bus activation, launches Quickshell and requests the user Polkit agent. It starts Mako and Hypridle when absent and resumes opted-in clipboard watchers.
4. [shell.qml](../ambar/ui/shell.qml) starts `status.py --stream` and requests `init`. It binds the focused workspace, MPRIS players, PipeWire sink and clock to the visual components. Commands can now arrive from Lua, Bash or the [IPC target](commands.md#quickshell-ipc).

Use **Super + Ctrl + R** to reload Hyprland. **Super + Alt + A** restarts the Quickshell instance and replaces its log. A new login exercises the full startup sequence.

## Surfaces and focus

| Component | Layer and behavior |
| --- | --- |
| [Wallpaper.qml](../ambar/ui/Wallpaper.qml) | One `ambar-wall` background per screen. Empty input region. Uses two asynchronously loaded images for the center-out reveal. |
| [Surface.qml](../ambar/ui/Surface.qml) | One `ambar` top surface. Holds workspaces, clock, controls and the four inline pages. |
| [Drawer.qml](../ambar/ui/Drawer.qml) | `ambar-notifications` right overlay on the panel's screen. Width 338, margins 52 above and 11 below. |
| [Settings.qml](../ambar/ui/Settings.qml) | `ambar-settings` full-screen overlay. A Loader creates the editor only while open. |

The top window is 376 logical pixels tall. Its exclusive zone stays at 46 while visible. Its input region covers the first 46 when closed and the full panel while expanded. A single reveal value drives the notch and the space on each side. The last page remains drawn during closing. A reversal starts at the current position and scales its duration by the square root of the remaining distance. The panel and drawer own their motion. Hyprland skips layer animations on Ambar surfaces. Below 1270 and 1000 logical pixels the surface uses more compact rules. A full bar hide is a separate operation.

The notch requests keyboard focus on demand when expanded. A focus grab closes it on an outside click. The open drawer takes exclusive keyboard focus and remains visible through the outgoing animation. For a full slide, the configured duration is multiplied by 0.86 on entry and 0.65 on exit. Settings takes exclusive keyboard focus while editing.

[Session.qml](../ambar/ui/Session.qml) loads only while the power menu is open. It emits a fixed action name after confirmation. The login theme in [Main.qml](../sddm/ambar/Main.qml) runs under SDDM outside the desktop. It reads its own flower image. The shell attaches the optional idle inhibitor to its visible bar.

## Status and CPU use

[status.py](../ambar/status.py) accepts one request per line. Responses are JSON pairs of request name and changed fields. Identical samples normally produce no output. Repeated volume and brightness requests can still trigger feedback at a limit. A `native` suffix indicates that Quickshell can read PipeWire volume directly.

| Context | Work |
| --- | --- |
| Shell initialization | Load preferences, defaults, palette catalog, system sample and appearance |
| Ordinary bar | Sample every 8, 15 or 30 seconds |
| Overview or System | Sample every 4 seconds and refresh on entry |
| Open Inbox | Refresh every 3 seconds and query Mako for active and recent items |
| Hidden bar | Pause the periodic status timer |
| Player page with a player | Update track position each second |
| Clock | Use minute precision unless seconds are enabled or recording is active |
| Volume and brightness input | Coalesce pending IPC feedback over 75 ms |

The battery reader checks Linux system power supplies, skips peripherals and tries capacity, energy or charge. If none provides a valid reading, the UI can show an unknown value. Used memory comes from `MemTotal` minus `MemAvailable`. The address reader prioritizes an eligible interface with carrier and a low default route metric. It reads its IPv4 address and netmask locally. A connection with only IPv6 can show **No IPv4**.

## Settings and theme writes

[preferences.py](../ambar/preferences.py) validates a complete draft before applying it. The helper and [theme.py](../ambar/theme.py) share a `.write` file lock. Saving updates changed compositor and Mako files and replaces the settings file. Palette previews stay in memory. On save, a palette change renders application files in a staging directory and replaces only changed files. The sampled colors in `wall-colors.json` allow a return to automatic colors without decoding the wallpaper again. If writing fails, the helper restores the overwritten template contents. Reload requests happen after the write. A failed reload may require a new session.

Periodic samples pause during the reveal and drawer transitions. When the gallery opens, `theme.py` streams one JSON card per image. The shell batches the first three cards, then up to 64 at a time, with a 140 ms publication timer. It stops an unfinished scan after leaving the gallery for 380 ms.

A wallpaper change builds a new `.theme-*` directory, then swaps the `active` symlink and removes the old managed generation. The controller tries a color-only border update first. If that fails it requests a compositor configuration reload. It refreshes Quickshell, asks Mako to reload and sends a reload signal to the user's Kitty processes. The QML wallpaper waits for the incoming image to be ready. Rapid changes are reconciled after a transition finishes.

The generated `borders.json` supplies the live Hyprland refresh while `colors.lua` holds the same values for a fresh start. These overrides leave the application palette untouched. Fastfetch and the KDE scheme are rendered in the same transaction.

## Notifications and user input

The Mako service owns notification delivery. [The status reader](../ambar/status.py) normalizes Mako JSON, strips markup and limits displayed strings. The drawer filters the list locally. Dismissal, restore and default actions go through `makoctl`. The `forget` request drops the shell's copy after closing.

[picker.py](../ambar/picker.py) uses Rofi and returns a selected row index. [connections.py](../ambar/connections.py) chooses an active network backend. [control.py](../ambar/control.py) handles project paths, screenshot destinations and clipboard choices. The [Bash menu](../ambar/menu.bash) launches the same controller once per selection.

## Recording lifecycle

[recorder.py](../ambar/recorder.py) uses a nonblocking session lock to prevent concurrent captures. It validates the selection, chooses the requested output monitor for audio and starts wf-recorder with libx264 and yuv420p. A private FIFO carries the stop request. The process waits for the pipe or child exit using a Linux process descriptor.

A stop request sends SIGINT to the managed child so it can finalize the container. A successful save requires a clean exit and a video stream reported by ffprobe. This checks the stream's presence. Play the result to check motion, framing and sound.

The microphone recorder has its own lock, FIFO, elapsed time and output path. It uses the default Pulse input, runs FFmpeg in a separate process group and verifies a positive audio duration with ffprobe. A session can have one voice note and one video running together.

[Source map](../CONTRIBUTING.md#where-to-make-a-change) · [Commands](commands.md) · [Privacy](privacy.md)
