[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/desktop.md)

# Daily use

[The notch](#the-notch) · [Notifications](#notifications) · [Recording](#screen-recording) · [Clipboard](#clipboard-history) · [Workspaces](#workspaces-and-projects)

## The notch

Click the clock or press **Super + Shift + A**. The clock stays on the bar while the full date lives in Overview. **Tab** cycles through the four pages. Outside the gallery, **Left** and **Right** switch pages and **Space** toggles playback. **Esc** or a click outside closes the notch.

| Control | What it does |
| --- | --- |
| Clock | Click for the start page, right-click for wallpapers, middle-click for play or pause, scroll for volume |
| Skyline | Click for apps, right-click for help, middle-click for wallpapers |
| Workspace dots | Click a number to focus it. A filled dot marks another occupied workspace |
| Layout | Cycle Master, Dwindle and Monocle on the current workspace |
| Local address | Click for Wi-Fi or right-click to toggle IP privacy |
| Speaker | Left click mutes, scroll adjusts volume, right click selects output, middle click selects microphone |
| Bell or Inbox | Open notifications on the right |
| Gear | Open the [settings window](customize.md) |

**Overview** puts volume, brightness, a terminal, projects, notes, a region screenshot, recording, lock and power controls within reach. **Player** follows an MPRIS player and supports seeking when the player does. **Wallpapers** accepts a search term, arrow keys and Enter. **System** shows the battery, uptime, memory and local IPv4 prefix.

| [Player](../media/player.jpg) | [System](../media/system.jpg) |
| --- | --- |
| ![Media player and seek bar](../media/player.jpg) | ![System information and quick controls](../media/system.jpg) |

## Notifications

![Notification center open on the right](../media/inbox.jpg)

Press **Super + Shift + N**, click the bell or choose **Inbox** in the notch. The panel slides in from the right. It refreshes every three seconds while open. Switch between **All**, **Active** and **Recent**. Click a live notification with a default action to open it. Use **×** to dismiss an active item, **Dismiss** to dismiss the active group or **Restore** to bring one back.

To empty both lists, press **Clear all** and then **Confirm** within 3.5 seconds. This includes recent items even if the filter is set to Active. Wait until the next refresh before checking the result. Pressing **Ctrl + Delete** twice inside the drawer also clears both lists. **Esc** cancels the pending confirmation. Closing the drawer cancels it too. New arrivals can change the list during cleanup.

**Quiet** and **Super + Shift + D** toggle Mako's do-not-disturb mode. Mako keeps up to 24 recent items. The default popups use a 302 × 108 frame with no border. Two fit in the stack by default. Low-priority alerts default to 3.5 seconds. Critical alerts have no default timeout. The [Notifications settings](customize.md#notifications) change the popup stack, timeouts and message previews. Hiding previews leaves titles and app names visible.

## Voice notes

![Saving a voice note in Overview](../media/voice.jpg)

1. Choose a microphone with **Super + Alt + I**. Use **Super + Alt + M** for mute. **System → Audio** opens the full mixer. Set a comfortable gain and check that the input is unmuted. The recorder rejects an output monitor.
2. Open **Overview → Voice** or press **Super + Alt + V**. After capture starts, closing the notch reveals **MIC** and elapsed time. The button now says **Save**.
3. Speak for a few seconds. Press the shortcut again or click **Save** once. Wait for the saved notification. **Super + Alt + Shift + V** opens `~/Music/Voice Notes/`.
4. Play the newest FLAC or Opus file. Choose the format in **Settings → Recording → Voice notes**. It contains one channel at 48 kHz. The screen recorder's system audio setting is independent. When both are running, the notch shows **REC + MIC** and the voice timer. Stop each recorder separately before logging out.

If the timer never appears, run `pactl get-default-source` and `pactl list short sources`. Choose a hardware input instead of a name ending in `.monitor`. Check `ffmpeg -devices` for Pulse input support. In a terminal, `python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" voice` stays open while capturing. Toggle it with the shortcut to finish.

## Session controls

![Session actions over Bridge](../media/session.jpg)

**Super + Escape** opens the power menu with **Lock** selected. **Super + Ctrl + Q** opens it at **Log out**. Move with the arrows or Tab. Enter or Space selects. Lock takes effect immediately. For log out, restart and shut down, press again to confirm. Changing selection or waiting six seconds cancels confirmation. When leaving the session the controller asks both recorders to finish and cancels the exit if a recorder stays busy. **Esc** first backs out of confirmation, then closes the overlay. If the shell is unavailable, the controller can show a Rofi prompt.

For a presentation or a long read, use **System → Keep awake** or **Super + Alt + K**. The button changes to **Awake**. Press it again when finished. Idle inhibition requires compositor support and pauses while the bar is hidden. It resets on shell restart. **Super + X** still locks the session.

## Screen recording

1. Focus the monitor you want to record. Press **Super + Shift + R**, choose **Record** in Overview or press **R** in `ambar-menu`.
2. Choose **Screen** or **Region**, then use the row marked **Silent** or **System audio**. With Region, drag a rectangle inside one display. **Esc** cancels selection.
3. Look for the red **REC** timer beside the clock. When the notch is open, a red dot appears beside its close button and Overview shows **Stop**.
4. Press **Super + Alt + R**, press the start shortcut again or click **Stop**. Wait for the save notification before logging out.
5. Open `~/Videos/Recordings` with **Super + Ctrl + Shift + R**.

| [While recording](../media/recorder.jpg) | [Stop and save](../media/stop.jpg) |
| --- | --- |
| ![The clock with a red timer](../media/recorder.jpg) | ![The Stop button in Overview](../media/stop.jpg) |

The [recorder](../ambar/recorder.py) launches wf-recorder for the selected display or area. Region dimensions round down to even pixels. One video and one voice note can run at the same time. Stop each one separately. System audio uses the monitor of the default output, so it includes other applications playing through that device. If the monitor is missing, Ambar cancels the recording. The menu never selects a microphone.

The default is H.264 video at 30 fps in an MKV file. [Choose another format or frame rate](customize.md#recording) before starting. A successful save requires the recorder to exit cleanly and ffprobe to find a video stream. Ambar asks the recorder to stop when you lock through its controls. Stop manually before suspending, switching sessions or signing out.

> [!TIP]
> Before recording a demo, hide the IP with **Super + U**, enable **Quiet**, and check which windows are visible. Hiding the bar also hides the recording indicator. **Super + Alt + R** still stops the recording.

## Screenshots

**Print** captures the whole desktop, **Alt + Print** captures the focused window and **Super + Shift + S** selects an area. Each image goes to the Wayland clipboard and `~/Pictures/Screenshots`. Press **Super + Shift + O** to open the folder. **Super + F6** copies a screen color.

## Clipboard history

History starts disabled. Press **Super + Shift + V** and select **Save text** or **Save text and images** to enable it. Copy an item, reopen the picker and type to filter the numbered rows. **Enter** copies the selection. Paste in your application as usual. **Alt + D** removes one entry.

History can include sensitive text and screenshots. Ambar stores up to 80 items on disk in `~/.local/state/ambar/clips.db`. **Super + Ctrl + V** asks for confirmation before stopping Ambar's watchers and clearing the database. The current clipboard and files in your screenshot folder remain available.

## Workspaces and projects

Master starts with one full-height window on the left. New tiled windows stack on the right in opening order. The initial split is 50/50. A single window uses the whole available area. The split follows the monitor size and the bar reservation.

Open regular Kitty terminals with **Super + Enter**. **Super + Shift + Enter** swaps the focused tile with the main window. **Super + N** resets the split. **Super + Ctrl + T** returns the current workspace to Master and brings the focused window back into the grid, including a pinned or maximized window. Running the shortcut twice keeps it tiled. Special workspaces keep their floating behavior.

Use **Super + 1–9** for a workspace. Add **Shift** to move the focused window and follow, or **Alt** to send it without switching. **Super + M** parks the window and **Super + Shift + M** brings one back. The floating terminal, notes and btop have separate toggles.

Create a directory under `~/Projects`. **Super + F4** opens the project picker for a terminal. **Super + F5** starts both Neovim and Kitty there. The picker checks one directory level below each supported project root. See [project tools](apps.md#projects-and-notes) and the [tiling walkthrough](tiling.md).

In interactive Bash, `ambar` prints a short system summary. `ambar-menu` accepts the arrows, lowercase J/K, numbers 1–9, **S** for settings, **W** for Wi-Fi, **R** for recording, **C** for clipboard and **Q** to quit. **Ctrl + Left** adds or removes a leading `sudo` without running the command. Review the line before pressing Enter.

In the bundled Neovim setup, press **Space** followed by lowercase **w** to save, **e** to browse files, **o** for a path, **b** for buffers, **h** to clear search or **t** for a terminal. Press **Esc** twice to leave terminal mode.

## Connections and files

**Super + I** opens the Wi-Fi picker. It uses NetworkManager if active, otherwise standalone iwd. Select a visible network or **Refresh networks**. Select the current connection to disconnect with confirmation. Use your network manager directly for hidden or enterprise profiles.

**Super + O** opens Dolphin with the current palette. If a running Dolphin process keeps a different theme, close its windows and launch **Ambar Files** again. KDE user overrides can take priority.

[Keyboard reference](shortcuts.md) · [Settings](customize.md) · [Troubleshooting](troubleshooting.md)
