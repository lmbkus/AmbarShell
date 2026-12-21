import json
import os
import re
import shutil
import subprocess as sp
import sys
import time
from datetime import datetime
from pathlib import Path

from status import ROOT, STATE, output

HOME = Path.home()
ACTIVE = ROOT / "active"
CONFIG = ROOT.parent
SHELL = ["quickshell" if shutil.which("quickshell") or not shutil.which("qs") else "qs", "-p", str(ROOT / "ui/shell.qml")]
ROFI = ["rofi", "-no-config", "-theme", str(ACTIVE / "rofi.rasi"), "-i"]
SCREENS = HOME / "Pictures/Screenshots"
SINK = "@DEFAULT_AUDIO_SINK@"
PAGES = {"inbox": 4, "center": 5, "overview": 0, "player": 1, "gallery": 2, "calendar": 6}
ACTIONS = {
    "Ambar Settings": "settings",
    "Overview and controls": "overview",
    "Applications": "apps",
    "Wallpaper gallery": "gallery",
    "Open project": "project",
    "Code and terminal": "session",
    "Quick notes": "notes",
    "Music player": "player",
    "Local network": "network",
    "Show or hide IP": "privacy",
    "Sound settings": "audio",
    "Choose speakers or headphones": "audio-output",
    "Choose microphone": "audio-input",
    "Mute or unmute microphone": "mic",
    "Notifications": "inbox",
    "Toggle quiet notifications": "quiet",
    "System monitor": "monitor",
    "Focus timer": "timer",
    "Keyboard shortcuts": "help",
    "Pick a color": "pick-color",
    "Screen recorder": "record",
    "Open recordings": "recordings",
    "Capture region": "region",
    "Capture active window": "window",
    "Screenshot folder": "captures",
    "Next wallpaper": "next",
    "Restore Bridge": "reset",
    "Wallpaper folder": "folder",
    "Calendar": "calendar",
    "Edit Hyprland config": "config",
    "Restart Ambar": "restart",
    "Lock screen": "lock",
    "Power menu": "power",
    "Voice note · Start or stop": "voice",
    "Open voice notes": "voice-notes",
    "Keep awake · Toggle": "awake",
}
COMMANDS = {
    "term": ["kitty"],
    "rescue": ["foot"],
    "edit": ["kitty", "nvim"],
    "config": ["kitty", "nvim", CONFIG / "hypr/hyprland.lua"],
    "monitor": ["kitty", "btop"],
    "notes": [*SHELL, "ipc", "call", "ambar", "side", "1"],
    "audio": ["pavucontrol"],
    "browser": ["firefox"],
    "pick-color": ["hyprpicker", "-a"],
    "next-track": ["playerctl", "next"],
    "prev-track": ["playerctl", "previous"],
    "play": ["playerctl", "play-pause"],
    "apps": ROFI
    + [
        "-show",
        "drun",
        "-show-icons",
        "-icon-theme",
        "Papirus-Dark",
        "-display-drun",
        "Apps",
        "-terminal",
        "kitty",
    ],
    "run": ROFI + ["-show", "run", "-display-run", "Run", "-terminal", "kitty"],
}


def run(*args, **kw):
    return sp.run(args, check=False, **kw)


def spawn(*args):
    return sp.Popen(
        args,
        start_new_session=True,
        stdin=sp.DEVNULL,
        stdout=sp.DEVNULL,
        stderr=sp.DEVNULL,
    )


def notify(text):
    run("notify-send", "-a", "Ambar", "Ambar", str(text))


def ipc(*args):
    return (
        run(
            *SHELL, "ipc", "call", "ambar", *args, stdout=sp.DEVNULL, stderr=sp.DEVNULL
        ).returncode
        == 0
    )


def refresh(kind="status"):
    ipc("refresh", kind if kind in ("light", "volume") else "status")


def refresh_borders():
    try:
        palette = json.loads(
            (
                (ACTIVE / "borders.json")
                if (ACTIVE / "borders.json").exists()
                else (ACTIVE / "palette.json")
            ).read_text()
        )
        colors = [palette[name] for name in ("amber", "ember", "line")]
        if not all(
            isinstance(c, str) and re.fullmatch(r"#[a-fA-F0-9]{6}", c) for c in colors
        ):
            return False
        a, b, line = [f'"rgb({c[1:]})"' for c in colors]
        command = (
            "hl.config({general={col={active_border={colors={"
            + a
            + ","
            + b
            + "},angle=50},inactive_border="
            + line
            + "}}})"
        )
        return output("hyprctl", "eval", command).strip().lower() == "ok"
    except (OSError, ValueError, TypeError, KeyError):
        return False


def clean(s):
    return " ".join("".join(x for x in str(s) if x.isprintable()).split())


ACTION_ICONS = {
    "settings": "preferences-system",
    "overview": "view-grid",
    "apps": "view-app-grid",
    "gallery": "preferences-desktop-wallpaper",
    "project": "folder-development",
    "session": "utilities-terminal",
    "notes": "accessories-text-editor",
    "player": "multimedia-player",
    "network": "network-wireless",
    "privacy": "preferences-system-privacy",
    "audio": "multimedia-volume-control",
    "audio-output": "audio-headphones",
    "audio-input": "audio-input-microphone",
    "mic": "microphone-sensitivity-muted",
    "inbox": "preferences-desktop-notification",
    "quiet": "notifications-disabled",
    "monitor": "utilities-system-monitor",
    "timer": "preferences-system-time",
    "help": "input-keyboard",
    "pick-color": "color-picker",
    "record": "media-record",
    "recordings": "folder-videos",
    "region": "edit-select",
    "window": "camera-photo",
    "captures": "folder-pictures",
    "next": "go-next",
    "reset": "edit-undo",
    "folder": "folder-pictures",
    "battery": "battery",
    "calendar": "x-office-calendar",
    "config": "text-x-script",
    "restart": "view-refresh",
    "lock": "system-lock-screen",
    "power": "system-shutdown",
    "voice": "audio-input-microphone",
    "voice-notes": "folder-music",
    "awake": "weather-clear",
}


def choose(prompt, items, wide=False, icons=None):
    if not items:
        return None
    argv = ROFI + ["-dmenu", "-format", "i", "-no-custom", "-p", prompt]
    if wide:
        argv += [
            "-theme-str",
            'window {width: 755px;} listview {lines: 12;} element-text {font: "JetBrainsMono Nerd Font 10";}',
        ]
    rows = [
        str(a)
        .replace("\x00", "")
        .replace("\n", " ")
        .replace("\r", " ")
        .replace("\x1f", " ")
        for a in items
    ]
    if icons is not None:
        argv += ["-show-icons", "-icon-theme", "Papirus-Dark"]
        rows = [
            row + "\0icon\x1f" + icon for row, icon in zip(rows, icons, strict=True)
        ]
    r = run(*argv, text=True, input="\n".join(rows) + "\n", stdout=sp.PIPE)
    if r.returncode == 0 and r.stdout.strip().isdecimal():
        i = int(r.stdout)
        if i < len(items):
            return i
    return None


def select(prompt, mapping):
    if mapping is ACTIONS:
        i = choose(
            prompt, list(mapping), icons=[ACTION_ICONS[a] for a in mapping.values()]
        )
    else:
        i = choose(prompt, list(mapping))
    return list(mapping.values())[i] if i is not None else None


def confirm(title):
    return choose(title, ["Cancel", "Confirm"]) == 1


def start():
    run(
        "dbus-update-activation-environment",
        "--systemd",
        "WAYLAND_DISPLAY",
        "XDG_CURRENT_DESKTOP",
        "HYPRLAND_INSTANCE_SIGNATURE",
        "GTK_THEME",
        "QT_QPA_PLATFORMTHEME",
        "KDE_COLOR_SCHEME_PATH",
        "XDG_CONFIG_DIRS",
        "XDG_DATA_DIRS",
    )
    shell_start()
    run("systemctl", "--user", "start", "hyprpolkitagent.service")
    if not output("pgrep", "-u", str(os.getuid()), "-x", "mako"):
        spawn("mako", "-c", ACTIVE / "mako")
    if not output("pgrep", "-u", str(os.getuid()), "-x", "hypridle"):
        import preferences
        config = ROOT / "idle.conf"
        preferences.replace_text(config, preferences.idle_config(ROOT, preferences.load()))
        spawn("hypridle", "-c", config)


def shell_start():
    with (STATE / "shell.log").open("w") as log:
        sp.Popen(
            SHELL + ["-n"],
            start_new_session=True,
            stdout=log,
            stderr=sp.STDOUT,
            stdin=sp.DEVNULL,
        )


def switch():
    clients = json.loads(output("hyprctl", "-j", "clients") or "[]")
    clients = [
        c
        for c in clients
        if c.get("mapped")
        and c.get("workspace", {}).get("id", 0) > 0
        and re.fullmatch(r"0x[0-9a-fA-F]+", c.get("address", ""))
    ]
    clients.sort(key=lambda c: c.get("focusHistoryID", 0))
    if clients:
        clients = clients[1:] + clients[:1]
    i = choose(
        "Windows",
        [
            f"{c['workspace']['id']}    {clean(c['class'])}    {clean(c['title'])}"
            for c in clients
        ],
    )
    if i is not None:
        run(
            "hyprctl",
            "dispatch",
            'hl.dsp.focus({window="address:' + clients[i]["address"] + '"})',
        )


def project(pair):
    roots = [
        HOME / n for n in ("Projects", "projects", "proyectos") if (HOME / n).is_dir()
    ]
    if not roots:
        roots = [HOME / "Projects"]
        roots[0].mkdir(exist_ok=True)
    paths = [
        p
        for parent in roots
        for p in [parent]
        + sorted(
            x for x in parent.iterdir() if x.is_dir() and not x.name.startswith(".")
        )
    ]
    i = choose(
        "Workspace" if pair else "Projects", [p.relative_to(HOME) for p in paths]
    )
    if i is not None:
        cmd = ["kitty", "--directory", paths[i]]
        if pair:
            spawn(*cmd, "nvim", ".")
            time.sleep(0.28)
        spawn(*cmd)


def screenshot(action):
    time.sleep(0.32)
    cmd = ["grim"]
    if action == "region":
        geom = output_long("slurp")
        if not geom:
            return
        cmd += ["-g", geom]
    if action == "window":
        win = json.loads(output("hyprctl", "-j", "activewindow") or "{}")
        if not win.get("size"):
            return
        x, y = win["at"]
        w, h = win["size"]
        cmd += ["-g", f"{x},{y} {w}x{h}"]
    SCREENS.mkdir(parents=True, exist_ok=True)
    path = SCREENS / datetime.now().strftime("%Y-%m-%d_%H-%M-%S_%f.png")
    r = run(*cmd, "-", stdout=sp.PIPE)
    if r.returncode or not r.stdout.startswith(b"\x89PNG"):
        return notify("Capture failed")
    path.write_bytes(r.stdout)
    copied = run("wl-copy", "--type", "image/png", input=r.stdout).returncode == 0
    notify(("Copied and saved " if copied else "Saved ") + path.name)


def output_long(*cmd):
    r = run(*cmd, stdout=sp.PIPE, text=True)
    return r.stdout.strip() if not r.returncode else ""


def power(action, confirmed=False):
    if action == "power":
        action = select(
            "Power",
            {
                "Cancel": None,
                "Lock": "lock",
                "Log out": "logout",
                "Restart": "reboot",
                "Shut down": "poweroff",
            },
        )
    if not action:
        return
    if action == "lock":
        import recorder

        recorder.stop()
        recorder.stop_voice()
        if not output("pgrep", "-u", str(os.getuid()), "-x", "hyprlock"):
            import locker

            locker.lock()
    elif confirmed or confirm(
        {"logout": "Log out?", "reboot": "Restart?", "poweroff": "Shut down?"}[action]
    ):
        import recorder

        if not recorder.finish_sessions():
            return notify("Saving a recording. Wait for the file and try again.")
        if action == "logout":
            run("hyprctl", "dispatch", "hl.dsp.exit()")
        else:
            run("systemctl", action)


def select_audio(is_input):
    from picker import pick

    kind = "source" if is_input else "sink"
    if is_input:
        import recorder

        if recorder.voice_started():
            return notify("Save the current voice note before switching microphones.")
    try:
        devices = json.loads(output("pactl", "--format=json", "list", kind + "s"))
    except ValueError:
        devices = []
    current = output("pactl", "get-default-" + kind)
    candidates = []
    for item in devices if isinstance(devices, list) else []:
        name = item.get("name") if isinstance(item, dict) else None
        if not isinstance(name, str) or not name or name.startswith("-"):
            continue
        if is_input and (
            name.endswith(".monitor")
            or item.get("device_class") == "monitor"
            or (item.get("properties") or {}).get("device.class") == "monitor"
        ):
            continue
        candidates.append((name, clean(item.get("description") or name)))
    if not candidates:
        return notify("No audio devices found. Check PipeWire and pactl.")
    candidates.sort(key=lambda row: (row[0] != current, row[1].casefold()))
    labels = [
        ("●   " if name == current else "    ") + label for name, label in candidates
    ]
    index, _ = pick(
        "Microphone" if is_input else "Output",
        labels,
        "●  Default    ·    Enter  Select    ·    Esc  Cancel",
    )
    if index is None:
        return
    name, label = candidates[index]
    if name != current and run("pactl", "set-default-" + kind, name).returncode:
        return notify("Device unavailable. Open sound settings and try again.")
    notify(("Microphone · " if is_input else "Output · ") + label)
    refresh()


def dolphin(*paths):
    env = os.environ.copy()

    def with_default(key, first, default):
        rest = (env.get(key) or default).split(":")
        return ":".join(dict.fromkeys([str(first)] + [p for p in rest if p]))

    env.update(
        QT_QPA_PLATFORMTHEME="kde",
        QT_STYLE_OVERRIDE="Breeze",
        KDE_COLOR_SCHEME_PATH=str(ACTIVE / "share/color-schemes/Ambar.colors"),
        XDG_CONFIG_DIRS=with_default("XDG_CONFIG_DIRS", ACTIVE / "kde", "/etc/xdg"),
        XDG_DATA_DIRS=with_default(
            "XDG_DATA_DIRS", ACTIVE / "share", "/usr/local/share:/usr/share"
        ),
    )
    sp.Popen(
        ["dolphin", "--new-window", *map(str, paths)],
        env=env,
        start_new_session=True,
        stdin=sp.DEVNULL,
        stdout=sp.DEVNULL,
        stderr=sp.DEVNULL,
    )


def clear_notices():
    from status import notices

    def call(*args):
        if run("makoctl", *args).returncode:
            raise ValueError("Could not clear notifications.")

    initial = notices()
    if initial["noticeError"]:
        raise ValueError("Notification history is unavailable.")
    recent = [n for n in initial["notices"] if not n["live"]]
    call("mode", "-a", "ambar-clearing")
    try:
        call("dismiss", "-a", "-h")
        for _ in recent:
            call("restore")
            call("dismiss", "-h")
    finally:
        run("makoctl", "mode", "-r", "ambar-clearing")
        refresh()


def dispatch(a, *args):
    STATE.mkdir(parents=True, exist_ok=True)
    if a in COMMANDS:
        spawn(*COMMANDS[a])
    elif a == "start":
        start()
    elif a == "restart":
        run(*SHELL, "kill")
        time.sleep(0.3)
        shell_start()
    elif a == "settings":
        if not ipc("settings"):
            notify("Start Ambar with Super + Alt + A, then open Settings again")
    elif a in PAGES:
        if not ipc("toggle", str(PAGES[a])):
            notify("Press Super + Alt + A to restart Ambar")
    elif a == "bar":
        ipc("bar")
    elif a == "layout":
        if args == ("previous",):
            run("hyprctl", "eval", "ambar_layout(-1)")
        elif len(args) == 1 and args[0] in ("grid", "master", "dwindle", "monocle"):
            run("hyprctl", "eval", f'ambar_layout("{args[0]}")')
        elif len(args) == 2:
            ipc("layout", args[1], args[0].title())
        elif args:
            raise ValueError("Unknown layout")
        else:
            run("hyprctl", "eval", "ambar_layout(1)")
    elif a == "actions":
        choice = select("Actions", ACTIONS)
        if choice:
            dispatch(choice)
    elif a == "help":
        choose("Shortcuts", (ROOT / "shortcuts.txt").read_text().splitlines(), True)
    elif a == "switch":
        switch()
    elif a in ("project", "session"):
        project(a == "session")
    elif a in ("region", "screen", "window"):
        screenshot(a)
    elif a in ("record", "record-stop", "recordings"):
        import recorder

        if a == "record-stop":
            if not recorder.stop():
                notify("No recording in progress.")
        elif a == "recordings":
            recorder.FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
            dolphin(recorder.FOLDER)
        else:
            recorder.menu(notify, refresh)
    elif a in ("voice", "voice-notes"):
        import recorder

        if a == "voice":
            recorder.voice(notify, refresh)
        else:
            recorder.VOICE_FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
            dolphin(recorder.VOICE_FOLDER)
    elif a == "awake":
        ipc("awake")
    elif a == "network":
        import connections

        connections.show()
        refresh()
    elif a in ("audio-output", "audio-input"):
        select_audio(a == "audio-input")
    elif a == "files":
        dolphin(*(args or [HOME]))
    elif a in ("folder", "captures", "live-folder"):
        folder = SCREENS if a == "captures" else HOME / "Pictures/Wallpapers"
        if a == "live-folder":
            folder /= "Live"
        folder.mkdir(parents=True, exist_ok=True)
        dolphin(folder)
    elif a == "privacy":
        f = STATE / "private"
        if f.exists():
            f.unlink()
        else:
            f.touch()
        refresh()
    elif a in ("dismiss-note", "open-note"):
        if not args or not re.fullmatch("[1-9][0-9]{0,9}", args[0]):
            raise ValueError("Invalid notification ID")
        run("makoctl", *(["dismiss", "-h"] if a == "dismiss-note" else ["invoke"]), "-n", args[0])
        refresh()
    elif a in ("dismiss-all", "restore-note"):
        if a == "dismiss-all":
            run("makoctl", "dismiss", "-a")
        else:
            run("makoctl", "restore")
        refresh()
    elif a == "clear-notices":
        clear_notices()
    elif a == "quiet":
        run("makoctl", "mode", "-t", "do-not-disturb")
        refresh()
    elif a == "battery":
        from status import battery_status

        pct, status = battery_status()
        notify(f"{pct}% · {status}" if pct is not None else status)
    elif a == "timer":
        mins = select(
            "Focus",
            {"5 minutes": 5, "15 minutes": 15, "25 minutes": 25, "50 minutes": 50},
        )
        if mins:
            notify(f"Focus for {mins} minutes")
            time.sleep(60 * mins)
            notify("Time for a break")
    elif a in ("next", "previous", "random", "reset", "choose"):
        import theme

        theme.change(a, *args)
        changed = refresh_borders()
        if not changed:
            run("hyprctl", "reload", "config-only")
        ipc("wallpaper" if changed else "reset")
        run("makoctl", "reload")
        run("pkill", "-USR1", "-u", str(os.getuid()), "-x", "kitty")
    elif a == "reload":
        run("hyprctl", "reload")
        ipc("reset")
    elif a in ("power", "logout"):
        if not ipc("session", "1" if a == "logout" else "0"):
            power(a)
    elif a == "lock":
        power(a)
    elif a == "session-confirm":
        if len(args) != 1 or args[0] not in ("lock", "logout", "poweroff", "reboot"):
            raise ValueError("Invalid session request")
        power(args[0], confirmed=True)
    elif a in ("volume", "up", "down", "mute", "mic"):
        if a in ("mute", "mic"):
            run(
                "wpctl",
                "set-mute",
                SINK if a == "mute" else "@DEFAULT_AUDIO_SOURCE@",
                "toggle",
            )
        else:
            import preferences
            step = preferences.load()["volumeStep"]
            value = (
                f"{max(0, min(100, int(args[0])))}%"
                if a == "volume"
                else (f"{step}%+" if a == "up" else f"{step}%-")
            )
            run("wpctl", "set-volume", "-l", "1", SINK, value)
        if a == "mic":
            mic = output("wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@")
            notify(
                "Microphone muted"
                if "MUTED" in mic
                else "Microphone on"
                if mic
                else "Microphone unavailable"
            )
        refresh("volume" if a != "mic" else "")
    elif a in ("light", "brighter", "darker"):
        value = (
            f"{max(3, min(100, int(args[0])))}%"
            if a == "light"
            else ("+5%" if a == "brighter" else "5%-")
        )
        run("brightnessctl", "-c", "backlight", "-n3", "set", value)
        refresh("light")
    else:
        raise ValueError("Unknown action")


if __name__ == "__main__":
    os.umask(0o077)
    try:
        dispatch(*sys.argv[1:])
    except (OSError, ValueError, IndexError) as e:
        print(e, file=sys.stderr)
        if shutil.which("notify-send"):
            notify(str(e))
        sys.exit(1)
