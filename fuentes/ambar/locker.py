import fcntl
import json
import os
import subprocess
from pathlib import Path

import preferences

ROOT = Path(__file__).resolve().parent
ACTIVE = ROOT / "active"


def pam_directory():
    for name in ("/etc/pam.d", "/usr/lib/pam.d"):
        if (Path(name) / "hyprlock").is_file():
            return name


def begin():
    prefs = preferences.load()
    pam = pam_directory()
    if prefs["lockEngine"] == "shapes" and pam:
        values = {
            k: v for k, v in prefs.items() if k.startswith("lock") or k in ("hour12", "weatherCity", "economy", "accent", "animations", "motion")
        }
        try:
            palette = json.loads((ACTIVE / "palette.json").read_text())
            if isinstance(palette, dict):
                values["palette"] = palette
                values["tint"] = palette["amber"]
        except (OSError, ValueError, KeyError):
            pass
        env = dict(
            os.environ,
            AMBAR_FACE=json.dumps(values),
            AMBAR_WALL=((ACTIVE / "wallpaper.png") if prefs["lockWall"] == "current"
                        else ROOT / (prefs["lockWall"] + ".webp")).as_uri(),
            AMBAR_BASE=str(ROOT) + "/",
            AMBAR_PAM_DIR=pam,
        )
        try:
            result = subprocess.run(
                ["quickshell", "-p", str(ROOT / "locker/shell.qml")],
                env=env,
                check=False,
                stdin=subprocess.DEVNULL,
            )
            if result.returncode == 0:
                return
        except OSError:
            pass
    subprocess.run(
        ["hyprlock", "--grace", "0", "-c", str(ACTIVE / "lock.conf")], check=True
    )


def lock():
    try:
        handle = (ROOT / ".session-lock").open("a")
    except OSError:
        return subprocess.run(
            ["hyprlock", "--grace", "0", "-c", str(ACTIVE / "lock.conf")], check=True
        )
    with handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        try:
            begin()
        finally:
            try:
                subprocess.run(["quickshell", "-p", str(ROOT / "ui/shell.qml"), "ipc",
                                "call", "ambar", "resting", "false"],
                               timeout=2, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            except (OSError, subprocess.TimeoutExpired):
                pass
