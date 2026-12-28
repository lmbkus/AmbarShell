import fcntl
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import plugins
from storage import write_text

FILE = (
    Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state")
    / "ambar/settings.json"
)
PALETTES = json.loads((Path(__file__).parent / "preset/palettes.json").read_text())
OPTIONS = {
    "animations": [True, False],
    "gtkMode": ["dark", "system", "light", "palette"],
    "plugins": [{}],
    "digitalFont": ["Inter", "Clarity City", "Bebas Neue"],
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
    "edgeStyle": ["subtle", "hover", "keys"],
    "hour12": [False, True],
    "seconds": [False, True],
    "username": [True, False],
    "workspaceIcons": [True, False],
    "workspaceIndicator": ["frame", "line", "pill", "dot"],
    "notchApp": [True, False],
    "ram": [False, True],
    "address": [True, False],
    "battery": [False, True],
    "track": [True, False],
    "feedback": [800, 1350, 2200, 0],
    "motion": [220, 360, 520, 0],
    "wallMotion": [400, 780, 0],
    "pulse": [False, True],
    "poll": [8, 15, 30],
    "tiling": ["grid", "master", "dwindle", "monocle"],
    "windows": ["spring", "glide", "off", "zoom"],
    "spaces": ["pan", "slide", "fade", "vertical", "off"],
    "corners": [8, 15, 0, 22],
    "border": [0, 2, 1, 3],
    "blur": [True, False],
    "drawerSpeed": [190, 320, 0],
    "timeout": [5000, 3000, 8000],
    "stack": [2, 1, 3],
    "preview": [True, False],
    "fps": [60, 30, 15, 24],
    "quality": [18, 23, 28],
    "encoder": ["veryfast", "ultrafast", "superfast"],
    "container": ["mp4", "mkv"],
    "widgetLayout": [{
        "digital": [980, 260, 125],
        "month": [980, 1000, 100],
        "cava": [0, 1000, 100],
    }],
    "widgetStyles": [{
        "disk": {"opacity": 38},
        "digital": {"stacked": True, "opacity": 100, "family": "JetBrains Mono"},
        "month": {"opacity": 86, "family": "Inter"},
    }],
    "widgetGradient": [18, 0, 36, 55],
    "widgetShadow": [20, 0, 34, 50],
    "widgetOpacity": [60, 82, 96, 0],
    "widgetStyle": ["soft", "round", "square"],
    "widgetEntry": [180, 360, 600, 0],
    "widgetScreen": ["all", "primary"],
    "widgetSnap": [True, False],
    "lockEngine": ["shapes", "hyprlock"],
    "lockFace": ["flower", "bloom", "circle", "type"],
    "lockSymbols": ["shapes", "dots"],
    "lockBlur": [0.72, 0, 0.35, 1],
    "lockDim": [0.36, 0.18, 0.55, 0.75],
    "lockSize": [308, 240, 372],
    "lockMotion": [440, 260, 650, 0],
    "wallEffect": ["circle", "fade", "slide", "split", "zoom"],
    "wallGallery": ["dock", "carousel", "grid"],
    "launcherMotion": ["rise", "fade", "off"],
    "notchEffect": ["spring", "drop", "expand", "float", "fold", "bloom"],
    "panelEffect": ["glide", "slide", "rise", "fade"],
    "pageEffect": ["rise", "glide", "zoom", "fade", "off"],
    "calendarEffect": ["cascade", "slide", "fade", "off", "wave"],
    "gapInner": [3, 5, 0, 8],
    "gapOuter": [6, 11, 0, 18],
    "shadow": [False, True],
    "edgeSpeed": [175, 280, 0],
    "edgeWidth": [50, 41, 35],
    "volumeStep": [5, 2, 10],
    "weatherCity": ["Off"],
    "lockAnalog": [True, False],
    "lockFont": ["Serif", "Inter", "JetBrains Mono"],
    "lockWall": ["current", "dahlias", "bridge", "ink", "crimson"],
    "lockStatus": [True, False],
    "lockAgenda": [False, True],
    "lockWeather": [False, True],
    "lockMedia": [False, True],
    "lockCava": [False, True],
    "lockAlerts": ["off", "count", "titles"],
    "lockIdle": [600, 120, 300, 900],
    "lockScreenOff": [720, 300, 600, 1200],
    "lockWake": ["wake", "keep"],
    "economy": [False, True],
    "windowSpeed": [100, 75, 135],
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
DEFAULTS["palette"] = "Ash"


WIDGETS = (
    "month",
    "music",
    "system",
    "disk",
    "power",
    "uptime",
    "day",
    "sound",
    "network",
    "world",
    "space",
    "cava",
    "orbit",
    "vinyl",
    "analog",
    "digital",
    "weather",
    "temp",
    "brightness",
    "memory",
    "cpu",
)


def valid_layout(value):
    return isinstance(value, dict) and all(
        (name in WIDGETS or name == "clock")
        and isinstance(slot, list)
        and len(slot) == 3
        and all(type(i) is int for i in slot)
        and 0 <= slot[0] <= 1000
        and 0 <= slot[1] <= 1000
        and 65 <= slot[2] <= 150
        for name, slot in value.items()
    )


WIDGET_FONTS = ("Inter", "Clarity City", "Bebas Neue", "JetBrains Mono", "Serif")


def valid_widget_styles(value):
    if not isinstance(value, dict):
        return False
    for name, style in value.items():
        if name not in WIDGETS or not isinstance(style, dict):
            return False
        if "stacked" in style and (name != "digital" or type(style["stacked"]) is not bool):
            return False
        if style.keys() - {"color", "surface", "opacity", "family", "stacked"}:
            return False
        for field in ("color", "surface"):
            if field in style and not (
                isinstance(style[field], str) and re.fullmatch(r"#[0-9a-fA-F]{6}", style[field])
            ):
                return False
        if "opacity" in style and not (
            type(style["opacity"]) is int and 0 <= style["opacity"] <= 100
        ):
            return False
        if "family" in style and style["family"] not in WIDGET_FONTS:
            return False
    return True


def validate(data, strict=False):
    from places import coordinates
    if not isinstance(data, dict) or (strict and data.keys() != OPTIONS.keys()):
        raise ValueError("Incomplete settings")
    result = DEFAULTS.copy()
    for key, allowed in OPTIONS.items():
        value = data.get(key)
        if key == "weatherCity" and coordinates(value) is not None:
            result[key] = value
        elif key == "plugins" and plugins.valid_settings(value):
            result[key] = value
        elif key == "widgetLayout" and valid_layout(value):
            layout = value.copy()
            if "clock" in layout:
                old_clock = layout.pop("clock")
                if not ({"digital", "analog"} & layout.keys()):
                    layout["digital"] = old_clock
            result[key] = layout
        elif key == "widgetStyles" and valid_widget_styles(value):
            result[key] = value
        elif key == "wallEffect" and not strict and value == "dissolve":
            result[key] = "circle"
        elif (
            key in TINTS
            and isinstance(value, str)
            and re.fullmatch(r"#[a-fA-F0-9]{6}", value)
        ):
            result[key] = value.lower()
        elif any(type(value) is type(choice) and value == choice for choice in allowed):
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
    write_text(FILE, text, sync=True)


def idle_config(root, options):
    source = (Path(__file__).parent / "preset/idle.conf").read_text()
    delay = options["lockIdle"]
    off = max(delay + 30, options["lockScreenOff"])
    source = source.replace("AMBAR_DIR", str(root))
    source = source.replace("timeout = 600", f"timeout = {delay}")
    source = source.replace("timeout = 720", f"timeout = {off}")
    if options["lockWake"] == "keep":
        source = "".join(line for line in source.splitlines(True) if "after_sleep_cmd" not in line)
    return source


GTK_PALETTE = "gtk-palette.css"


def gtk_palette_css(config, active, enabled):
    css = config / "gtk-4.0/gtk.css"
    if css.is_symlink():
        if enabled:
            raise ValueError("GTK palette requires a regular gtk-4.0/gtk.css")
        return lambda: None
    original = css.read_text() if css.exists() else None
    uri = (active / GTK_PALETTE).as_uri()
    directive = f'@import url("{uri}");'
    remaining = "".join(
        line for line in (original or "").splitlines(keepends=True)
        if not line.strip().startswith(directive)
    )
    if enabled:
        remaining = directive + "\n" + remaining
    updated = remaining if remaining else None
    if original == updated or (original == "" and updated is None):
        return lambda: None

    def write(content):
        if content is None:
            css.unlink(missing_ok=True)
        else:
            css.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
            write_text(css, content)

    write(updated)
    return lambda: write(original)


def gtk_scheme(mode, active=None):
    schema = "org.gnome.desktop.interface"
    targets = {
        "light": ("Adwaita", "prefer-light"),
        "dark": ("Adwaita-dark", "prefer-dark"),
        "palette": ("Adwaita", "prefer-dark"),
        "system": ("Adwaita", "default"),
    }
    keys = ("gtk-theme", "color-scheme")

    def setting(action, key, *args):
        return subprocess.run(
            ["gsettings", action, schema, key, *args],
            timeout=4, check=True, capture_output=True, text=True
        ).stdout.strip()

    previous = [setting("get", key) for key in keys]
    config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
    ini = config / "gtk-4.0/settings.ini"
    original = ini.read_text() if ini.is_file() and not ini.is_symlink() else None
    updated = None
    if original is not None:
        updated, hits = re.subn(r"(?m)^gtk-theme-name=.*$", "gtk-theme-name=" + targets[mode][0], original)
        if not hits:
            updated = re.sub(
                r"(?m)^\[Settings\]\s*$",
                "[Settings]\ngtk-theme-name=" + targets[mode][0],
                original,
                count=1,
            )

    undo_css = None

    def restore():
        if undo_css:
            undo_css()
        if updated != original:
            write_text(ini, original)
        for key, value in zip(keys, previous):
            try:
                setting("set", key, value)
            except Exception:
                pass

    try:
        for key, value in zip(keys, targets[mode]):
            setting("set", key, value)
        if updated != original:
            write_text(ini, updated)
        if active is not None:
            undo_css = gtk_palette_css(config, active, mode == "palette")
    except Exception:
        restore()
        raise
    return restore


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
        if options["gtkMode"] == "palette":
            files[GTK_PALETTE] = theme.gtk_palette(palette)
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
        undo_gtk = None
        try:
            for name, text in files.items():
                path = theme.ACTIVE / name
                old = path.read_text() if path.exists() else None
                if old != text:
                    path.parent.mkdir(parents=True, exist_ok=True)
                    before[name] = old
                    write_text(path, text)
            if options["gtkMode"] != prior["gtkMode"]:
                undo_gtk = gtk_scheme(options["gtkMode"], theme.ACTIVE)
            save(options)
        except BaseException:
            if undo_gtk:
                undo_gtk()
            for name, text in before.items():
                if text is None:
                    (theme.ACTIVE / name).unlink(missing_ok=True)
                else:
                    write_text(theme.ACTIVE / name, text)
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
