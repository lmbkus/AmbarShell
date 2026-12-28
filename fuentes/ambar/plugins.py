import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

PLUGIN_ID = re.compile(r"[a-z][a-z0-9_-]{0,47}")
DESKTOP_ID = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,179}\.desktop")
ICON = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,95}")
MANIFEST_KEYS = {"name", "desktopId", "icon"}


def plain_text(value, *, empty=False):
    return (
        isinstance(value, str) and len(value) <= 64
        and all(char.isprintable() for char in value)
        and (empty or bool(value.strip()))
    )


def valid_shortcut(shortcut):
    return (
        isinstance(shortcut, dict)
        and plain_text(shortcut.get("name"))
        and isinstance(shortcut.get("desktopId"), str)
        and DESKTOP_ID.fullmatch(shortcut["desktopId"]) is not None
        and isinstance(shortcut.get("icon"), str)
        and ICON.fullmatch(shortcut["icon"]) is not None
    )


def valid_settings(value):
    return isinstance(value, dict) and all(
        PLUGIN_ID.fullmatch(key) is not None
        and valid_shortcut(shortcut)
        and shortcut.keys() == MANIFEST_KEYS | {"enabled", "label"}
        and type(shortcut["enabled"]) is bool
        and plain_text(shortcut["label"], empty=True)
        for key, shortcut in value.items()
    )


def read_manifest(url):
    location = urlsplit(url)
    if location.scheme != "file" or location.netloc or location.query or location.fragment:
        raise ValueError("Choose a local JSON manifest.")
    path = Path(unquote(location.path))
    if path.suffix.lower() != ".json" or not path.is_file():
        raise ValueError("Choose a local JSON manifest.")
    with path.open("rb") as stream:
        content = stream.read(8193)
    if len(content) > 8192:
        raise ValueError("The manifest exceeds 8 KiB.")
    manifest = json.loads(content)
    if not isinstance(manifest, dict) or not {"id", "name", "desktopId"} <= manifest.keys() <= MANIFEST_KEYS | {"id"}:
        raise ValueError("The manifest needs id, name and desktopId.")
    plugin_id = manifest.pop("id")
    manifest.setdefault("icon", "application-x-executable")
    if not isinstance(plugin_id, str) or not PLUGIN_ID.fullmatch(plugin_id) or not valid_shortcut(manifest):
        raise ValueError("Check the plugin ID, name, icon and .desktop ID.")
    return {"id": plugin_id, "shortcut": manifest}


if __name__ == "__main__":
    try:
        result = read_manifest(sys.argv[1])
    except (OSError, UnicodeError, json.JSONDecodeError):
        result = {"error": "Could not read the JSON manifest."}
    except ValueError as exc:
        result = {"error": str(exc)}
    print(json.dumps(result))
