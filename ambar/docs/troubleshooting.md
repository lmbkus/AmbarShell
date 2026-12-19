[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/troubleshooting.md)

# Troubleshooting

## Two configuration folders

Run `bash install.sh --check` from the extracted project as your normal user. Inspect the selected source and the planned paths. The [installation guide](install.md#two-managed-installations) explains which preferences will be kept active and how the second copy can be restored. Never share a state directory with a bug report.

## Missing notch

Try **Super + Shift + B** to show a hidden bar. If that fails, press **Super + Alt + A** once. A restart replaces the log. Capture the first error before restarting again.

```bash
hyprctl configerrors
quickshell -V
tail -60 "${XDG_STATE_HOME:-$HOME/.local/state}/ambar/shell.log"
```

Read the final `caused by` line for the component and location. Confirm that the installed UI folder contains `shell.qml`, `Surface.qml`, `Wallpaper.qml`, `Drawer.qml` and `Settings.qml` together. The case of each filename matters. Use the installed entry point inside Hyprland. The shell relies on its generated theme and Wayland layer surfaces.

```bash
ui="${XDG_CONFIG_HOME:-$HOME/.config}/ambar/ui/shell.qml"
quickshell -p "$ui" kill
quickshell -p "$ui"
```

If the log points to a graphics driver issue, try `QT_QUICK_BACKEND=software quickshell -p "$ui"` for one diagnostic run. Stop the foreground process with Ctrl + C before using the restart shortcut.

## Login or configuration problems

Use a TTY if your normal session will not start. Inspect the installed configuration from the same account.

```bash
Hyprland --verify-config -c "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
```

For uneven workspace motion, open **Super + , → Windows**. Try **Glide** with **Background blur** disabled, then try **Fade** for workspaces. Save and switch between the same two workspaces. Repeat with **Motion & power → Music animation** disabled if the bar is playing music. Compare one setting at a time.

If colors stay the same after a wallpaper change, choose **Palettes → Follow wallpaper** and save. If the generated palette is missing, run the following from a terminal and check again. This resets the wallpaper to Bridge.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" reset
```

If you want your prior desktop back, use [the snapshot restore steps](install.md#roll-back). Keep the backup directory intact until you have verified your login.

## Floating or overlapping windows

Open three terminals with **Super + Enter** on a free workspace. You should see one tall terminal on the left and two on the right. If the bar shows Monocle, the layout deliberately gives one window the available space. Choose Master with **Super + Tab**.

For a regular window covering the others, focus it and press **Super + Ctrl + T**. This exits fullscreen or maximized mode, removes pinning and turns off floating for the selected window. **Super + T** toggles floating in both directions. **Super + Z**, **Super + F2** and **Super + F3** open separate floating tools. Toggle each with its own shortcut. If a window still overlaps, [inspect its state and geometry](tiling.md#inspect-a-troublesome-window).

## Notifications

Send a sample alert, then open **Super + Shift + N** and select **All**.

```bash
notify-send 'Ambar' 'Test notification'
makoctl mode
makoctl list
```

If quiet mode is active, press **Super + Shift + D**. If another daemon handles alerts, disable its autostart before signing in again. An independently started Mako process may be using a different config. The bundled startup command passes the generated `active/mako` file explicitly. Settings saved while Mako is unavailable apply when it starts through Ambar.

## Recorder

```bash
command -v wf-recorder slurp ffprobe pactl
hyprctl monitors
pactl get-default-sink
pactl list short sources
tail -40 "${XDG_STATE_HOME:-$HOME/.local/state}/ambar/recorder.log"
```

- **No video** — try Screen with Silent first. Check that the compositor supports screen capture and the selected output is active. The log appears once capture starts.
- **No audio** — check for a source named after the default sink with a `.monitor` suffix. Confirm that PipeWire, WirePlumber and PipeWire Pulse are running for your account.
- **Region fails** — drag within one monitor. Try a smaller rectangle at 24 fps and Fastest encoding.
- **No save alert** — check Quiet mode, the recordings directory and the log. Allow time for encoding to finish before logging out.

## Common desktop issues

| Symptom | First check |
| --- | --- |
| Settings do not stick | Check ownership and free space under `~/.local/state/ambar`. Start a fresh session if saved compositor changes have not taken effect. |
| Blank icons | Run `fc-match "JetBrainsMono Nerd Font"` and `fc-match Inter`. Start a new session after installing fonts. |
| Wi-Fi picker has no service | Run `systemctl is-active NetworkManager iwd`. Check the service you already use. Avoid two independent managers controlling the same adapter. |
| Unknown battery | Run `ls /sys/class/power_supply`. Ambar reads system batteries exposed by Linux and skips peripherals. If the kernel reports none, the panel displays an unknown value. |
| Missing IP | Toggle **Super + U**, then inspect System. The bar may hide labels on narrow displays. |
| Volume or brightness unavailable | Run `wpctl status` and `brightnessctl -l`. Check the default output and the backlight device. |
| Stale app colors | Open a new Kitty window or press **Ctrl + Shift + F5**. Reopen Dolphin through **Super + O**. Focus the editor to refresh its colors. |
| Existing Neovim theme | Try `nvim -u ~/.config/ambar/init.lua` with the default config path. |
| No Bash shortcuts | Run `type ambar-menu` in a new interactive Bash terminal. Check the include in `~/.bashrc` and any conflicting Readline bindings. |

When reporting a bug, include the exact action, what you expected, what happened and relevant version numbers. Remove personal information from logs and screenshots before sharing.

[Install](install.md) · [Desktop](desktop.md) · [Home](../README.en.md)
