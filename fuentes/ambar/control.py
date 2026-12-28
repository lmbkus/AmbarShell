import json
import os
import re
import shutil
import subprocess as sp
import sys
import time
from datetime import datetime
from pathlib import Path

from status import ROOT, STATE, backlight, output
from storage import write_text

HOME = Path.home()
ACTIVE = ROOT / "active"
CONFIG = ROOT.parent
SHELL = ["quickshell" if shutil.which("quickshell") or not shutil.which("qs") else "qs", "-p", str(ROOT / "ui/shell.qml")]
SCREENS = HOME / "Pictures/Screenshots"
SINK = "@DEFAULT_AUDIO_SINK@"
COMMANDS = {
    "edit": ["kitty", "nvim"],
    "config": ["kitty", "nvim", CONFIG / "hypr/hyprland.lua"],
    "monitor": ["kitty", "btop"],
    "help": ["kitty", "--title", "Ambar · Shortcuts", "less", ROOT / "shortcuts.txt"],
    "audio": ["pavucontrol"],
    "audio-output": ["pavucontrol", "--tab=3"],
    "audio-input": ["pavucontrol", "--tab=4"],
    "browser": ["firefox"],
    "pick-color": ["hyprpicker", "-a"],
    "next-track": ["playerctl", "next"],
    "prev-track": ["playerctl", "previous"],
    "play": ["playerctl", "play-pause"],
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


def start():
    run(
        "dbus-update-activation-environment",
        "--systemd",
        "WAYLAND_DISPLAY",
        "XDG_CURRENT_DESKTOP",
        "HYPRLAND_INSTANCE_SIGNATURE",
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
        write_text(config, preferences.idle_config(ROOT, preferences.load()))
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


def restart_shell():
    if run(*SHELL, "kill").returncode == 0:
        deadline = time.monotonic() + 5
        while True:
            result = run(*SHELL, "list", "-j", text=True, stdout=sp.PIPE, timeout=3)
            try:
                instances = json.loads(result.stdout)
            except ValueError:
                instances = []
            if not instances:
                break
            if time.monotonic() >= deadline:
                raise ValueError("Quickshell is still closing. Try again shortly.")
            time.sleep(0.1)
    shell_start()


def network():
    if shutil.which("nmtui") and output("env", "LC_ALL=C", "nmcli", "-t", "-f", "RUNNING", "general") == "running":
        spawn("kitty", "--title", "Ambar · Network", "nmtui", "connect")
    elif shutil.which("iwctl") and output("systemctl", "is-active", "iwd.service") == "active":
        spawn("kitty", "--title", "Ambar · Wi-Fi", "iwctl")
    else:
        notify("Start NetworkManager or iwd to manage Wi-Fi.")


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


def session_action(action):
    import recorder

    if action == "lock":
        recorder.stop()
        if not output("pgrep", "-u", str(os.getuid()), "-x", "hyprlock"):
            import locker

            locker.lock()
        return
    if not recorder.finish_sessions():
        return notify("Saving a recording. Wait for the file and try again.")
    if action == "logout":
        run("hyprctl", "dispatch", "hl.dsp.exit()")
    else:
        run("systemctl", action)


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
        restart_shell()
    elif a == "settings":
        if not ipc("settings"):
            notify("Start Ambar with Super + Alt + A, then open Settings again")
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
            if len(args) > 1:
                raise ValueError("Unknown recording mode")
            recorder.menu(notify, refresh, args[0] if args else None)
    elif a == "network":
        network()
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
            notify("Press Super + Alt + A to restart Ambar")
    elif a == "lock":
        session_action("lock")
    elif a == "session-confirm":
        if len(args) != 1 or args[0] not in ("lock", "logout", "poweroff", "reboot"):
            raise ValueError("Invalid session request")
        session_action(args[0])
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
        device, _ = backlight()
        if device is None or not shutil.which("brightnessctl"):
            return
        value = (
            f"{max(3, min(100, int(args[0])))}%"
            if a == "light"
            else ("+5%" if a == "brighter" else "5%-")
        )
        run("brightnessctl", "--class=backlight", "--device", device, "-n3", "set", value)
        refresh("light")
    else:
        raise ValueError("Unknown action")


if __name__ == "__main__":
    os.umask(0o077)
    try:
        dispatch(*sys.argv[1:])
    except (OSError, ValueError, IndexError, sp.SubprocessError) as e:
        print(e, file=sys.stderr)
        if shutil.which("notify-send"):
            notify(str(e))
        sys.exit(1)
