[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/testing.md)

# Testing Ambar

Start with the [local test commands](../CONTRIBUTING.md#run-the-checks) from the project root. The automated suite runs with synthetic inputs, temporary files and offscreen Qt surfaces. Use a separate login with a working recovery console for the live desktop checklist.

## Rehearse an installation

Review the [1.0.0 test results](releases/1.0.0-checks.md) for the reference run. To exercise installation and restoration on your own machine, run `python3 tests/simulate.py` from the project root. See [practice run](install.md#practice-run) for requirements and expected output.

## Automated coverage

| Suite | What it exercises |
| --- | --- |
| [First edition](../tests/test_ambar.py) | Theme boundaries, original wallpapers, Opus verification, input filters, recording safety and launcher icons |
| [Integrated tools](../tests/test_features.py) | Color boundaries, file arguments, notification cleanup and recovery, microphone validation, synthetic FLAC capture |
| [Layout](../tests/layout.lua) | Loads the Lua bindings with a simulated Hyprland API. Checks Master defaults, layout cycling, cleanup of floating, pinned and maximized state, repeated recovery and special workspace exceptions |
| [Motion](../tests/test_motion.py) | Offscreen QML interactions, interrupted transitions, palette selection across eight families, settings drafts, recorder controls, Inbox slide and clear confirmation, simulated greeter rejection, opening and closing geometry at widths 1024, 1280, 1366, 1600 and 1920, wallpaper changes |
| [Desktop](../tests/test_desktop.py) | Notification parsing, clipboard consent and actions, Wi-Fi lists and filters |
| [Dotfiles](../tests/test_dotfiles.py) | Battery fallbacks, colors, failed theme writes, canceled power action, volume bounds and privacy |
| [Idle](../tests/test_idle.py) | Changed fields, repeated feedback, audio fallback and conditional status requests |
| [Command examples](../tests/test_commands.py) | Bash syntax in Markdown and installer routing with isolated command recorders, including package failure |
| [Installer](../tests/test_install.py) | Existing destinations, cancellation, rollback and protected directories |
| [Network](../tests/test_network.py) | Route priority, unplugged adapters, local networks, DHCP waits and address changes |
| [Preferences](../tests/test_preferences.py) | Persistence, invalid input, template regeneration and rollback |
| [Recorder](../tests/test_recorder.py) | Output and region commands, cancellation, monitor selection, stop handling and failed captures |
| [Refresh](../tests/test_refresh.py) | Color updates, workspace preservation and gallery behavior |
| [Documentation](../tests/test_docs.py) | Links, version, preferences, palettes, command coverage, shortcuts and package names |

A skipped Qt test means the environment lacks PySide6. Install the development dependencies and rerun before reviewing visual changes. Config validation and simulated callbacks cannot verify Wayland focus, actual tiling geometry, graphics performance, locking or device access.

## Live checklist

Record the compositor and shell versions, display size, scale and active layout. Use sample content throughout.

| Check | Procedure | Expected result |
| --- | --- | --- |
| Voice | Use **Super + Alt + V** twice a few seconds apart. Open the folder with **Super + Alt + Shift + V** | Timer, save message and a playable FLAC |
| Inbox | Send sample notifications in a disposable account and dismiss one. Press Clear all, wait four seconds, then repeat and confirm | First attempt expires. Both lists clear on confirmation |
| Greeter | [Preview SDDM](sddm.md) without real credentials | Flower image, readable account, session chooser and muted password prompt |
| File manager | Close Dolphin and launch separately from Rofi, Bash and the hotkey | Same colors and icons in all three runs |
| Details | Set distinct border colors, save and switch workspaces | Correct focus gradient and inactive edge |
| Session | Open the power menu, select Log out, press Enter once, then Esc twice | Confirmation cancels and the desktop stays open |
| Startup | Run `bash install.sh --check`, review the planned paths, install under a test account and sign in | One bar, a wallpaper and no errors from `hyprctl configerrors` |
| Master | On an empty workspace at 1600 × 900, open four Kitty windows with Super + Enter | One left tile and three right tiles. [Try the recovery sequence](tiling.md#recover-a-floating-window) twice |
| Exceptions | Try Super + Z, Super + F2 and Super + F3 | Each floating tool toggles independently. The tiled terminals keep their positions |
| Workspace state | Cycle layouts and gaps, visit another workspace and return | The chosen workspace has its own style. The layout label follows the focused workspace |
| Notch | Open, close and reverse mid-animation. Tab through the inline pages | Side controls return smoothly, tiling stays in place and the user can click the desktop below the closed bar |
| Settings | Edit the accent and start page. Cancel once, then save and reopen | Cancel discards the draft. Save persists the selection across a new session |
| Wallpaper | Switch quickly between bundled and personal images | The last chosen image fills the screen. Reopen Kitty and check the colors |
| Notifications | Send `notify-send 'Ambar' 'Test message'`. Open the bell, dismiss, restore and filter | The right panel shows the active and recent states. Quiet controls the popup |
| Clipboard | Enable text history, copy a harmless phrase, select it, paste, then clear and disable | The picker requests consent again the next time it opens |
| Video | Record a small region silently, then one screen with output audio. Try canceling a region | Check both saved files in a player. Canceling should leave no active recorder |
| Hardware | Test output mute, brightness, media keys, Wi-Fi listing and IP privacy | Available devices respond. Test the address label in System too |
| Lock | Verify keyboard layout, lock and unlock. Check the idle timers | Account password unlocks the session. The display wakes on input |
| Restore | Sign out, run [the snapshot restore](install.md#roll-back) and start a new session | Compare the managed paths to their original content. Personal media and package installs remain |

## Review the release tree

Run the following after staging only the intended source files. Inspect binary assets manually as well.

```bash
git diff --cached --check
git diff --cached --stat
git status --short
git ls-files --stage install.sh
```

Check that `install.sh` is executable, the README renders from the repository root and the preview image links to the demo. Verify the archive in a clean directory so local caches cannot mask missing files.

[Contributing](../CONTRIBUTING.md) · [Architecture](architecture.md) · [Troubleshooting](troubleshooting.md)
