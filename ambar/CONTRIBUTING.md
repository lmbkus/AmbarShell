[ambar](README.en.md) · [Español](CONTRIBUTING.es.md)

# Working on Ambar

Keep a source checkout separate from your installed desktop. Test changes under a disposable account before replacing personal dotfiles.

## Where to make a change

| Area | Source |
| --- | --- |
| Startup, key bindings, gestures, transitions | [hyprland.lua](hyprland.lua) |
| Session, IPC, layers and refresh timers | [shell.qml](ambar/ui/shell.qml) |
| Bar, Overview, Player, Wallpapers and System | [Surface.qml](ambar/ui/Surface.qml) |
| Notification center and popup template | [Drawer.qml](ambar/ui/Drawer.qml) · [Mako](ambar/preset/mako) |
| Settings controls and accepted values | [Settings.qml](ambar/ui/Settings.qml) · [preferences.py](ambar/preferences.py) |
| Palette extraction and generated files | [theme.py](ambar/theme.py) · [templates](ambar/preset) |
| Desktop actions and system readings | [control.py](ambar/control.py) · [status.py](ambar/status.py) |
| Recording, Wi-Fi and menu input | [recorder.py](ambar/recorder.py) · [connections.py](ambar/connections.py) · [picker.py](ambar/picker.py) |
| Installation, snapshots and restore | [install.py](install.py) · [package list](packages.txt) |

Keep new bindings in sync with [the searchable guide](ambar/shortcuts.txt) and [the keyboard reference](docs/shortcuts.md). Add a test for new preference values and check that a wallpaper change preserves them.

## Run the checks

Use Python 3.12 or newer on Linux. The Qt tests run offscreen with the software backend.

```bash
python3 -m venv .venv
.venv/bin/python -m pip install Pillow 'PySide6-Essentials>=6.9,<7'
PYTHONPATH=ambar .venv/bin/python -B -m unittest discover -v -s tests
bash -n install.sh
bash -n ambar/menu.bash
bash -n ambar/prompt.bash
luac -p hyprland.lua
luac -p ambar/init.lua
lua tests/layout.lua
```

Install FFmpeg with ffprobe to run the synthetic audio test on Linux. The test generates a tone locally. No audio input or real login credentials are needed.

For a separate installation rehearsal with real desktop dependencies, use `python3 tests/simulate.py`. The [practice run](docs/install.md#practice-run) uses an isolated temporary home and prints four checks. The package-route test in the Python suite uses command recorders for both sudo and Python.

Run `bash install.sh --check` on an Arch desktop with the runtime packages present. Review the CI workflow (`.github/workflows/checks.yml`) for the automated checks.

## Check a live session

- Open and close the notch during a transition. Confirm the side panels stay aligned.
- Try every settings page. Save a choice, switch wallpapers, then open Settings again. Check that Cancel discards a draft.
- Send a test alert. Open the right panel, filter the list, dismiss an active alert and restore it. Check Esc and clicks outside the panel.
- Switch workspaces with the keyboard and a gesture. Test each motion setting with blur disabled.
- Record a region and a whole monitor. Check a silent video and one with system audio. Stop from the keyboard and from Overview. Verify playback.
- Confirm that login, lock, unlock, audio and backlight work on the target machine.

Submit the smallest change that demonstrates the fix. Include steps to reproduce a bug and a screenshot for visible changes. Keep live configuration, recordings, logs, backups, IP addresses and clipboard databases out of the repository.

## Documentation and review

Keep the [English handbook](docs/README.md) and [Spanish handbook](docs/es/README.md) in sync. Keep commands copyable from the directory specified in each guide. Use relative links for files in the repository and include a short description for every screenshot.

- For a new preference, update the schema, the QML choices, [the reference](docs/preferences.md) and its JSON example.
- For a new action, update [the command table](docs/commands.md). If it has a binding, update both shortcut lists.
- For a dependency change, keep [packages.txt](packages.txt) and [the package guide](docs/dependencies.md) aligned. Explain which feature needs it.
- For a layout or animation change, include the display size, scale, layout and exact opening sequence. Run [the live checklist](docs/testing.md#live-checklist) on an available display.
- Use sample data for screenshots and videos. Check [privacy and local files](docs/privacy.md) before attaching diagnostics.

Describe what you ran locally and what still needs testing. Keep the release number in [VERSION](VERSION), the SDDM metadata, README, changelog and release notes consistent.
