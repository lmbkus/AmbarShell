import fcntl
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

FILE = (
    Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state")
    / "ambar/settings.json"
)
PALETTES = json.loads((Path(__file__).parent / "preset/palettes.json").read_text())
OPTIONS = {
    "palette": ["auto", *PALETTES],
    "accent": [
        "auto",
        "#ffb460",
        "#ff8e7a",
        "#f3a5d6",
        "#baaffe",
        "#8ac5ff",
        "#82dbc3",
    ],
    "shape": [18, 10, 4],
    "opacity": [100, 90, 80],
    "hour12": [False, True],
    "seconds": [False, True],
    "username": [True, False],
    "ram": [True, False],
    "address": [True, False],
    "battery": [True, False],
    "first": [0, 1, 2, 3, 4],
    "track": [True, False],
    "feedback": [1350, 800, 2200, 0],
    "motion": [360, 220, 520, 0],
    "wallMotion": [780, 400, 0],
    "pulse": [True, False],
    "poll": [8, 15, 30],
    "windows": ["glide", "spring", "off"],
    "spaces": ["slide", "fade", "vertical", "off"],
    "corners": [15, 0, 8, 22],
    "border": [2, 0, 1, 3],
    "blur": [False, True],
    "drawerFilter": [0, 1, 2],
    "drawerSpeed": [320, 190, 0],
    "timeout": [5000, 3000, 8000],
    "stack": [2, 1, 3],
    "preview": [True, False],
    "fps": [30, 15, 24, 60],
    "quality": [23, 28, 18],
    "encoder": ["ultrafast", "superfast", "veryfast"],
    "container": ["mkv", "mp4"],
    "voiceFormat": ["flac", "opus"],
}
TINTS = (
    "focused",
    "gradient",
    "unfocused",
    "popup",
    "clockTint",
    "spaceTint",
    "launcherTint",
)
for tint in TINTS:
    OPTIONS[tint] = [
        "auto",
        "#ffb460",
        "#ff806c",
        "#ff92bb",
        "#bc94ff",
        "#8baaff",
        "#6bcfff",
        "#68debe",
        "#b9e38a",
        "#e1c677",
        "#e0e0e0",
        "#686779",
    ]
DEFAULTS = {key: values[0] for key, values in OPTIONS.items()}


def validate(data, strict=False):
    if not isinstance(data, dict) or (strict and data.keys() != OPTIONS.keys()):
        raise ValueError("Incomplete settings")
    result = DEFAULTS.copy()
    for key, allowed in OPTIONS.items():
        value = data.get(key)
        if (
            key in TINTS
            and isinstance(value, str)
            and re.fullmatch(r"#[a-fA-F0-9]{6}", value)
        ):
            result[key] = value.lower()
        elif type(value) is type(allowed[0]) and value in allowed:
            result[key] = value
        elif strict:
            raise ValueError("Invalid option " + key)
    return result


def load():
    try:
        return validate(json.loads(FILE.read_text()))
    except (OSError, ValueError):
        return DEFAULTS.copy()


def save(data):
    text = json.dumps(validate(data, True), indent=2) + "\n"
    FILE.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=FILE.parent, delete=False) as out:
        path = Path(out.name)
        try:
            out.write(text)
            out.flush()
            os.fsync(out.fileno())
            path.replace(FILE)
        finally:
            path.unlink(missing_ok=True)


def replace_text(path, text):
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as out:
        tmp = Path(out.name)
        out.write(text)
    try:
        tmp.replace(path)
    finally:
        tmp.unlink(missing_ok=True)


def apply(data):
    import theme

    options = validate(data, True)
    with (theme.ROOT / ".write").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        palette = json.loads((theme.ACTIVE / "palette.json").read_text())
        files = {
            "desktop.lua": theme.desktop(options),
            "mako": theme.notifications(palette, options),
        }
        prior = load()
        changed = any(
            options[k] != prior[k]
            for k in ("palette", "focused", "gradient", "unfocused", "launcherTint")
        )
        if changed:
            raw = theme.ACTIVE / "wall-colors.json"
            wall = json.loads(raw.read_text()) if raw.exists() else palette
            with tempfile.TemporaryDirectory(dir=theme.ROOT) as temp:
                theme.render(Path(temp), wall, options)
                files = {
                    str(p.relative_to(temp)): p.read_text()
                    for p in Path(temp).rglob("*")
                    if p.is_file()
                }
        before = {}
        try:
            for name, text in files.items():
                path = theme.ACTIVE / name
                old = path.read_text() if path.exists() else None
                if old != text:
                    before[name] = old
                    replace_text(path, text)
            save(options)
        except BaseException:
            for name, text in before.items():
                if text is None:
                    (theme.ACTIVE / name).unlink(missing_ok=True)
                else:
                    replace_text(theme.ACTIVE / name, text)
            raise
    if changed and "desktop.lua" not in before:
        import control

        if not control.refresh_borders():
            before["desktop.lua"] = None
    for name, args in [
        ("kitty.conf", ["pkill", "-USR1", "-u", str(os.getuid()), "-x", "kitty"]),
        ("desktop.lua", ["hyprctl", "reload", "config-only"]),
        ("mako", ["makoctl", "reload"]),
    ]:
        if name in before:
            try:
                subprocess.run(args, check=args[0] != "pkill", timeout=4)
            except (OSError, subprocess.SubprocessError):
                print(
                    "Saved. Reload " + args[0] + " settings at login.", file=sys.stderr
                )


if __name__ == "__main__":
    apply(json.loads(sys.argv[1]))
