[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/privacy.md)

# Privacy and local files

## Microphone and login

Voice capture starts on a user action. **MIC** indicates an active voice note when the notch is closed. Stop and verify the result before switching accounts. Recordings under `~/Music/Voice Notes/` remain on disk after restoring dotfiles. Delete unwanted files yourself. The optional SDDM theme hands the login form to SDDM. Test the preview only with dummy text.

## Before sharing a screen

1. Use **Super + U** and confirm that System shows **Private**. Turning off the address label in Settings hides only the bar label. Neither control changes the network connection.
2. Check **Quiet** in the Inbox. **Super + Shift + D** toggles it. For ongoing privacy, disable **Show message body** in Settings. Titles, app names and recent items can still reveal information.
3. Check visible terminals, track titles, the Wi-Fi picker, window titles and the project list. The prompt can show a username, host, path and branch. Hiding the username in the bar affects the bar alone.
4. Record only the necessary area. **System audio** captures sound routed to the default output, including other applications. Use **Silent** when the sound is private.
5. Press **Super + Alt + R** to finish. Wait for the save message and review the clip before sharing it. A hidden bar also hides the recording indicator.

## Clipboard, notifications and connections

**Clipboard history is opt-in.** When enabled, background `wl-paste` watchers feed text, or text and images, to an on-disk cliphist database with a limit of 80 entries. Sensitive text can be captured. Treat the database and its backups as private.

- **Super + Shift + V** opens consent or the picker. **Alt + D** removes a selected row.
- **Super + Ctrl + V** asks to stop Ambar's watchers and wipe its history. It leaves the current Wayland clipboard, screenshot files and other clipboard managers alone. Check any error notification.
- To change from text and images to text only, clear and stop history first. This discards the saved entries. Reopen the picker and choose **Save text**.

The Inbox queries Mako for active and recent items. Closing the drawer requests that the status helper forget its copy. Mako can still retain recent items, even with message previews disabled. Quiet mode suppresses visible popups. It is separate from history.

The Wi-Fi picker uses Rofi's password mode. With NetworkManager the helper passes a prompted passphrase to `nmcli --ask` over standard input. With iwd the temporary D-Bus agent answers the service. Saved connection profiles belong to the selected backend. Do not publish network profiles.

## Storage map

The default folders below follow `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME` and `XDG_DATA_HOME` where applicable. Ambar uses the literal Pictures and Videos directories under your home directory for media.

| Default location | Contents |
| --- | --- |
| `~/.config/hypr/hyprland.lua` | Active compositor configuration and shortcuts |
| `~/.config/ambar/` | Installed shell, helper code, presets, restore script and backup pointer |
| `~/.config/ambar/active` | Symlink to a generated `.theme-*` directory. Contains the source path and wallpaper, which may be a copy of a personal photo |
| `~/.local/share/applications/` | User launchers `ambar-dolphin.desktop`, `org.kde.dolphin.desktop` and `ambar-settings.desktop` when installed |
| `~/.local/state/ambar/settings.json` | Saved preference values |
| `~/.local/state/ambar/private` | Presence masks the address in the shell |
| `~/.local/state/ambar/history` and `images` | Consent flags used to resume clipboard watchers |
| `~/.local/state/ambar/clips.db` | Saved clipboard entries |
| `~/.local/state/ambar/shell.log` | Shell startup and errors. Replaced on shell restart |
| `~/Music/Voice Notes/` | Saved microphone recordings |
| `~/.local/state/ambar/voice.log` | Last microphone capture log |
| `~/.local/state/ambar/recorder.log` | Output from the last video capture process |
| `~/.local/state/ambar/<timestamp>-<suffix>/` | Snapshot manifest, numbered file copies and any backed-up Ambar directory |
| `~/.cache/ambar/cards/` | Thumbnail JPEGs and palette JSON files. Removing an original does not remove its cached thumbnail |
| `$XDG_RUNTIME_DIR/ambar/` | Recorder session lock and temporary stop pipe. The fallback runtime root is `/run/user/<uid>` |
| `~/Pictures/Wallpapers/` | Personal gallery images, including subdirectories |
| `~/Pictures/Screenshots/` | PNG captures |
| `~/Videos/Recordings/` | MKV or MP4 captures |
| `~/notes.md` and `~/Projects/` | Notes and projects you create |

See [installer destinations](install.md#files-and-backups) for Bash, Kitty and editor hooks. A restore archives the current managed files and applies the snapshot. It leaves media, installed packages, preferences and caches in place. Stop clipboard history from the running session before restoring if you want the watchers disabled and history cleared.

## Locking the session

Test **Super + X** after verifying your keyboard layout. The Hyprlock theme includes the account name and a darkened, blurred wallpaper. Choose a suitable photo. Hypridle requests a lock at ten minutes and turns the display off at twelve minutes. The session requests a lock before sleep. Stop recordings yourself and wait for the file before suspending.

## What belongs in a repository

Publish a clean checkout with the bundled examples. Keep live settings, state, credentials, private photographs, recordings, shell history, logs and backup manifests outside it. Review every staged path, including binary assets. The project's [ignore rules](../.gitignore) help with common generated files. They cannot decide which photos or text are safe to publish.

[Installation and restore](install.md) · [Test checklist](testing.md) · [Reporting problems](../CONTRIBUTING.md)
