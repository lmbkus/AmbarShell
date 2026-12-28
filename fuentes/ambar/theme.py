import colorsys
import fcntl
import hashlib
import io
import json
import os
import random
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import preferences
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent
PRESET = ROOT / "preset"
ACTIVE = ROOT / "active"
CACHE = Path(os.getenv("XDG_CACHE_HOME") or Path.home() / ".cache") / "ambar" / "cards"
FOLDER = Path.home() / "Pictures" / "Wallpapers"
DEFAULT_WALL = ROOT / "fallen-angel.jpg"
BUILTIN = {
    DEFAULT_WALL: "The Fallen Angel",
    ROOT / "bridge.webp": "Bridge",
    ROOT / "dahlias.webp": "Dahlias",
    ROOT / "ink.webp": "Ink",
    ROOT / "crimson.webp": "Crimson",
}
VIDEOS = {".mp4", ".webm", ".mkv"}
FORMATS = {".png", ".jpg", ".jpeg", ".webp"}
DEFAULT = json.loads((PRESET / "palette.json").read_text())


def hsl(hue, saturation, lightness):
    rgb = colorsys.hls_to_rgb(hue % 1, lightness, saturation)
    return "#" + "".join(f"{round(v * 255):02x}" for v in rgb)


def palette(surface):
    bins = [0.0] * 36
    weight_sum = 0
    count = 0
    sample = ImageOps.fit(surface, (96, 54))
    for r, g, b in (
        sample.get_flattened_data()
        if hasattr(sample, "get_flattened_data")
        else sample.getdata()
    ):
        hue, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        count += 1
        if val < 0.055 or sat < 0.09:
            continue
        weight = sat**1.35 * (val**0.8)
        i = round(hue * 36) % 36
        weight_sum += weight
        for shift, factor in ((0, 1), (1, 0.56), (-1, 0.56), (2, 0.19), (-2, 0.19)):
            bins[(i + shift) % 36] += factor * weight
    i = max(range(36), key=bins.__getitem__)
    neutral = weight_sum < count * 0.008
    h = 0.59 if neutral else i / 36
    choices = [j for j in range(36) if 4 <= (j - i) % 36 <= 32]
    alt = max(choices, key=bins.__getitem__)
    second = alt / 36 if not neutral and bins[alt] > bins[i] * 0.055 else h + 0.09
    intensity = 0.27 if neutral else 0.79
    return {
        "bg": hsl(h, 0.29, 0.088),
        "panel": hsl(h, 0.26, 0.155),
        "line": hsl(h, 0.24, 0.29),
        "fg": hsl(h, 0.57, 0.941),
        "soft": hsl(h, 0.42, 0.84),
        "dim": hsl(h, 0.22, 0.68),
        "amber": hsl(h, intensity, 0.732),
        "ember": hsl(second, intensity, 0.72),
        "peach": hsl(h, intensity, 0.835),
        "green": hsl(0.34, 0.5, 0.725),
        "gold": hsl(0.115, 0.87, 0.705),
        "coral": hsl(0.006, 0.91, 0.735),
        "muted": hsl(h, 0.22, 0.46),
    }


def recolor(text, colors):
    aliases = {
        "bg": "171413 1a1410 181412 1c1715 221e1c",
        "panel": "352922 2e231d 3b2b23 2c231f 32251f 452f22 2e2420 271f1c",
        "line": "57443a 49362b 76513c 704532 68422e",
        "fg": "f5e4d2 fff2db fff2da f6e5d1 fff3d8 ffe6c7",
        "soft": "e2c5a3 efdbbf e4cbb5 f2cfaa ddbd9b eedac2",
        "dim": "ad9282 a08673 bb9c86 b99f83",
        "amber": "ffbc71 ffbe75 f6b695 ffc978",
        "ember": "ff9966 ff9375 e8abb7 e6a0a0",
        "peach": "ffcf90 ffda92 ffbeb4 ffdc98 ffdab4 ffdfb6 ffcf9d",
        "green": "b7ca86 c5d491 cee9a3",
        "coral": "ff815f ff7464",
    }
    mapping = {v: colors[k] for k, v in DEFAULT.items()}
    for name, values in aliases.items():
        for value in values.split():
            mapping["#" + value] = colors[name]
    return re.sub(r"#[a-fA-F0-9]{6}\b", lambda m: mapping.get(m[0].lower(), m[0]), text)


def library():
    FOLDER.mkdir(parents=True, exist_ok=True)
    users = sorted(
        (p for p in FOLDER.rglob("*") if p.suffix.lower() in FORMATS and p.is_file()),
        key=lambda p: str(p).casefold(),
    )
    return list(BUILTIN) + users


def live_library():
    folder = FOLDER / "Live"
    return sorted(
        (p for p in folder.rglob("*") if p.suffix.lower() in VIDEOS and p.is_file() and not p.is_symlink()),
        key=lambda p: str(p).casefold(),
    )


def title(path):
    label = BUILTIN.get(path) or path.stem
    return " ".join("".join(c for c in label if c.isprintable()).split()) or "Wallpaper"


def source():
    try:
        value = (ACTIVE / "source").read_text()
        return Path(value) if value else DEFAULT_WALL
    except OSError:
        return DEFAULT_WALL


def read_image(path):
    if path.suffix.lower() in VIDEOS:
        options = [[], ["-fflags", "+genpts+discardcorrupt", "-err_detect", "ignore_err"]]
        if path.suffix.lower() == ".mp4":
            options[1] += ["-ignore_editlist", "1"]
        for extra in options:
            try:
                frame = subprocess.run(
                    ["ffmpeg", "-nostdin", "-v", "error", "-protocol_whitelist", "file,pipe",
                     *extra, "-threads", "2", "-an", "-sn", "-dn", "-i", str(path),
                     "-map", "0:V:0", "-frames:v", "1", "-filter_threads", "1",
                     "-vf", "scale=1920:1080:force_original_aspect_ratio=decrease,format=rgb24",
                     "-f", "image2pipe", "-vcodec", "png", "-threads", "1", "-"],
                    capture_output=True, timeout=12, check=True
                )
            except subprocess.SubprocessError:
                continue
            if frame.stdout.startswith(b"\x89PNG"):
                path = io.BytesIO(frame.stdout)
                break
        else:
            raise ValueError("Could not decode video. Try importing a compatible copy with --video.")
    with Image.open(path, formats=("JPEG", "PNG", "WEBP")) as im:
        if im.width * im.height > 42000000:
            raise ValueError("Image over 42 megapixels")
        im.draft("RGB", (2560, 1440))
        im.thumbnail((3200, 2400))
        return ImageOps.exif_transpose(im).convert("RGB")


def colors(path, image):
    if path in BUILTIN:
        return json.loads((PRESET / (path.stem + ".json")).read_text())
    return palette(image)


def cache_key(path):
    info = path.stat()
    return hashlib.sha256(
        os.fsencode(path) + (b"-live2" if path.suffix.lower() in VIDEOS else b"") + f"-{info.st_size}-{info.st_mtime_ns}".encode()
    ).hexdigest()


def saved_palette(path):
    try:
        value = json.loads((CACHE / (cache_key(path) + ".json")).read_text())
        if (
            isinstance(value, dict)
            and value.keys() == DEFAULT.keys()
            and all(
                isinstance(c, str) and re.fullmatch(r"#[a-fA-F0-9]{6}", c)
                for c in value.values()
            )
        ):
            return value
    except (OSError, ValueError):
        pass
    return None


def card(path):
    try:
        key = cache_key(path)
        CACHE.mkdir(parents=True, exist_ok=True)
        sw = CACHE / (key + ".json")
        pic = CACHE / (key + ".jpg")
        if not saved_palette(path) or not pic.exists() or not pic.stat().st_size:
            img = read_image(path)
            with tempfile.TemporaryDirectory(dir=CACHE) as tmp:
                photo, table = Path(tmp) / "pic.jpg", Path(tmp) / "cols"
                ImageOps.fit(img, (420, 350)).save(photo, quality=91)
                table.write_text(json.dumps(colors(path, img)))
                photo.replace(pic)
                table.replace(sw)
        c = json.loads(sw.read_text())
        return dict(
            name=title(path),
            live=path.suffix.lower() in VIDEOS,
            path=str(path),
            image=pic.as_uri(),
            swatches=[c[k] for k in ("line", "dim", "amber", "ember", "peach", "fg")],
        )
    except (OSError, ValueError, Image.DecompressionBombError, KeyError, TypeError):
        if path.suffix.lower() in VIDEOS:
            return dict(name=title(path), live=True, path=str(path), image="", swatches=[], unavailable=True)
        return None


def dolphin_scheme(target, c):
    def rgb(key):
        value = c[key].lstrip("#")
        return ",".join(str(int(value[i : i + 2], 16)) for i in (0, 2, 4))

    parts = [
        "[General]",
        "Name=Ambar",
        "ColorScheme=Ambar",
        "font=Inter,10,-1,5,400,0,0,0,0,0",
        "",
        "[KDE]",
        "widgetStyle=Breeze",
        "SingleClick=false",
        "",
        "[Icons]",
        "Theme=Papirus-Dark",
        "",
        "[WM]",
        f"activeBackground={rgb('panel')}",
        f"activeForeground={rgb('fg')}",
        f"inactiveBackground={rgb('bg')}",
        f"inactiveForeground={rgb('dim')}",
    ]
    for group in (
        "Window",
        "View",
        "Button",
        "Selection",
        "Tooltip",
        "Complementary",
        "Header",
    ):
        highlight = group == "Selection"
        surface = (
            "amber" if highlight else "bg" if group in ("View", "Window") else "panel"
        )
        colors = {
            "BackgroundNormal": surface,
            "BackgroundAlternate": "peach"
            if highlight
            else "panel"
            if surface == "bg"
            else "line",
            "ForegroundNormal": "bg" if highlight else "fg",
            "ForegroundInactive": "panel" if highlight else "dim",
            "ForegroundActive": "bg" if highlight else "amber",
            "ForegroundLink": "bg" if highlight else "peach",
            "ForegroundVisited": "panel" if highlight else "ember",
            "ForegroundPositive": "green",
            "ForegroundNegative": "coral",
            "ForegroundNeutral": "gold",
            "DecorationFocus": "amber",
            "DecorationHover": "ember",
        }
        parts += ["", f"[Colors:{group}]"] + [
            f"{key}={rgb(value)}" for key, value in colors.items()
        ]
    conf = target / "kde"
    schemes = target / "share/color-schemes"
    conf.mkdir()
    schemes.mkdir(parents=True)
    data = "\n".join(parts) + "\n"
    (conf / "kdeglobals").write_text(data)
    (schemes / "Ambar.colors").write_text(data)
    (conf / "dolphinrc").write_text(
        "[General]\nShowFullPathInTitlebar=true\n[IconsMode]\nIconSize=64\n[DetailsMode]\nIconSize=24\n"
    )


def desktop(options):
    keys = (
        "tiling",
        "windows",
        "spaces",
        "corners",
        "border",
        "blur",
        "gapInner",
        "gapOuter",
        "shadow",
        "windowSpeed",
        "animations",
    )
    return "return {" + ",".join(k + "=" + json.dumps(options[k]) for k in keys) + "}\n"


def notifications(c, options):
    if options["popup"] != "auto":
        c = dict(c, amber=options["popup"])
    text = (PRESET / "mako").read_text()
    for key, value in c.items():
        text = text.replace("@" + key + "@", value[1:])
    return (
        text.replace("@body@", r"\n%b" if options["preview"] else "")
        .replace("@timeout@", str(options["timeout"]))
        .replace("@stack@", str(options["stack"]))
    )


def fastfetch(c):
    skyline = [
        "$1          ▃▅           ",
        "$1      ▂   ██▂      ▄   ",
        "$1  ▄  ▅█   ███ ▅▂  ██   ",
        "$2  █▅ ██ ▅ ███ ██▅ ██▃  ",
        "$2 ▅██▅██▃█████▅███████▅ ",
        "$3 ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀ ",
        "$3     ▀▀▀▀▀▀▀▀▀▀▀▀▀     ",
    ]
    return {
        "logo": {
            "type": "data",
            "source": "\n".join(skyline),
            "padding": {"right": 3},
            "color": {"1": c["peach"], "2": c["amber"], "3": c["ember"]},
        },
        "display": {
            "separator": "  ·  ",
            "color": {
                "keys": c["amber"],
                "title": c["peach"],
                "output": c["fg"],
                "separator": c["dim"],
            },
        },
        "modules": [
            "title",
            "os",
            "kernel",
            "shell",
            "wm",
            "memory",
            "uptime",
            {
                "type": "custom",
                "key": " ",
                "format": "  ".join(
                    "{#" + c[k] + "}●"
                    for k in (
                        "amber",
                        "ember",
                        "peach",
                        "green",
                        "gold",
                        "coral",
                        "soft",
                    )
                )
                + "{#}",
            },
        ],
    }


def contrasting_text(color):
    def linear(channel):
        x = channel / 255
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4

    lum = sum(
        w * linear(v)
        for w, v in zip((0.2126, 0.7152, 0.0722), bytes.fromhex(color[1:]))
    )
    return "#000000" if lum > 0.179 else "#ffffff"


def gtk_palette(c):
    colors = {
        "accent_color": c["amber"],
        "accent_bg_color": c["amber"],
        "accent_fg_color": contrasting_text(c["amber"]),
        "window_bg_color": c["bg"],
        "window_fg_color": c["fg"],
        "view_bg_color": c["panel"],
        "view_fg_color": c["fg"],
        "headerbar_bg_color": c["panel"],
        "headerbar_fg_color": c["fg"],
        "sidebar_bg_color": c["panel"],
        "sidebar_fg_color": c["fg"],
        "popover_bg_color": c["panel"],
        "popover_fg_color": c["fg"],
    }
    definitions = "".join(f"@define-color {key} {value};\n" for key, value in colors.items())
    return definitions + """
window.background, dialog {
    background-color: @window_bg_color;
    color: @window_fg_color;
}
headerbar, .view, textview text, popover > contents {
    background-color: @view_bg_color;
    color: @view_fg_color;
}
selection, row:selected, .view:selected, button.suggested-action {
    background-color: @accent_bg_color;
    color: @accent_fg_color;
}
"""


def session_colors(dest, c):
    for version, sheet in (("3.0", "Adwaita/gtk-contained-dark"), ("4.0", "Default/Default-dark")):
        folder = dest / "share/themes/ambar" / ("gtk-" + version)
        folder.mkdir(parents=True, exist_ok=True)
        css = f'''@import url("resource:///org/gtk/libgtk/theme/{sheet}.css");
@define-color theme_bg_color {c["bg"]};
@define-color theme_fg_color {c["fg"]};
@define-color theme_selected_bg_color {c["amber"]};
@define-color theme_selected_fg_color {contrasting_text(c["amber"])};
@define-color accent_bg_color {c["amber"]};
@define-color accent_fg_color {contrasting_text(c["amber"])};
@define-color accent_color {c["amber"]};
@define-color window_bg_color {c["bg"]};
@define-color window_fg_color {c["fg"]};
@define-color view_bg_color {c["panel"]};
@define-color view_fg_color {c["fg"]};
@define-color headerbar_bg_color {c["panel"]};
@define-color headerbar_fg_color {c["fg"]};
window.background, .background, dialog, popover > contents, menu, list, treeview {{
    background-color: {c["bg"]}; color: {c["fg"]};
}}
headerbar, entry, button, toolbar, .view, textview text {{
    background-image: none; background-color: {c["panel"]}; color: {c["fg"]};
    border-color: {c["line"]};
}}
window.csd, window.csd decoration {{ box-shadow: none; border-width: 0; }}
button:hover, menuitem:hover, row:hover {{ background-color: {c["line"]}; }}
selection, row:selected, .view:selected, button:checked, button.suggested-action, scale highlight {{
    background-color: {c["amber"]}; color: {contrasting_text(c["amber"])};
}}
'''
        for name in ("gtk.css", "gtk-dark.css"):
            (folder / name).write_text(css)
    keys = ["bg", "coral", "green", "amber", "peach", "ember", "soft", "fg"]
    (dest / "foot.ini").write_text(
        "[colors]\nbackground=" + c["bg"][1:] + "\nforeground=" + c["fg"][1:] + "\n"
        + "".join(f"{level}{i}={c[k][1:]}\n" for level in ("regular", "bright") for i, k in enumerate(keys))
    )


def render(dest, wall, options):
    (dest / "wall-colors.json").write_text(json.dumps(wall))
    choice = options["palette"]
    c = wall if choice == "auto" else preferences.PALETTES[choice]["colors"]
    (dest / "fastfetch.jsonc").write_text(
        json.dumps(fastfetch(c), ensure_ascii=False, indent=2)
    )
    (dest / "desktop.lua").write_text(desktop(options))
    (dest / "mako").write_text(notifications(c, options))
    dolphin_scheme(dest, c)
    session_colors(dest, c)
    (dest / preferences.GTK_PALETTE).write_text(gtk_palette(c))
    (dest / "palette.json").write_text(json.dumps(c))
    for name in ("kitty.conf", "sunset.vim", "lock.conf"):
        txt = recolor((PRESET / name).read_text(), c)
        txt = txt.replace("WALLPAPER_PATH", str(ACTIVE / "wallpaper.png"))
        for key, value in c.items():
            txt = txt.replace("@" + key + "@", value[1:])
        (dest / name).write_text(txt)
    borders = dict(c)
    for key, channel in (
        ("focused", "amber"),
        ("gradient", "ember"),
        ("unfocused", "line"),
    ):
        if options[key] != "auto":
            borders[channel] = options[key]
    (dest / "borders.json").write_text(json.dumps(borders))
    (dest / "colors.lua").write_text(
        "return {\n"
        + "".join(f'    {k}="rgb({v[1:]})",\n' for k, v in borders.items())
        + "}\n"
    )


def apply(path, origin=None):
    image = read_image(path)
    c = colors(path, image) if path in BUILTIN else saved_palette(path) or palette(image)
    with (ROOT / ".write").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        old = ACTIVE.resolve()
        dest = Path(tempfile.mkdtemp(dir=ROOT, prefix=".theme-"))
        try:
            options = preferences.load()
            render(dest, c, options)
            (dest / "source").write_text(str(origin or path))
            image.save(dest / "wallpaper.png", compress_level=2)
            with tempfile.TemporaryDirectory(dir=ROOT) as temp:
                link = Path(temp) / "active"
                link.symlink_to(dest.name)
                link.replace(ACTIVE)
        except BaseException:
            shutil.rmtree(dest, ignore_errors=True)
            raise
        if old.parent == ROOT and old.name.startswith(".theme-") and old != dest:
            shutil.rmtree(old, ignore_errors=True)


def change(action, argument=None):
    if action == "reset":
        return apply(DEFAULT_WALL)
    if action == "choose":
        chosen = Path(argument)
        if chosen not in BUILTIN and not (
            chosen.is_relative_to(FOLDER)
            and ".." not in chosen.parts
            and (chosen.suffix.lower() in FORMATS or chosen in live_library())
            and chosen.is_file()
        ):
            raise ValueError("Unknown wallpaper")
        return apply(chosen)
    paths = library()
    current = source()
    idx = paths.index(current) if current in paths else 0
    if action == "random":
        choices = [p for p in paths if p != current]
        random.shuffle(choices)
    else:
        step = 1 if action == "next" else -1
        choices = [
            paths[(idx + n * step) % len(paths)] for n in range(1, len(paths) + 1)
        ]
    for path in choices:
        try:
            return apply(path)
        except (OSError, ValueError, Image.DecompressionBombError):
            if path in BUILTIN:
                raise
    raise ValueError("No readable wallpapers")


if __name__ == "__main__":
    os.umask(0o077)
    os.nice(8)
    for p in library() + live_library():
        item = card(p)
        if item:
            print(json.dumps(item), flush=True)
