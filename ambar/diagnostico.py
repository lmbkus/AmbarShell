import json
import shutil
import subprocess
import sys
from pathlib import Path

import preferences


def run(*args):
    return subprocess.run(
        args, capture_output=True, text=True, check=True, timeout=6
    ).stdout.strip()


def main():
    issues = []

    def check(name, probe):
        try:
            ok = bool(probe())
        except (OSError, ValueError, TypeError, subprocess.SubprocessError):
            ok = False
        if not ok:
            issues.append(name)
        print(("[ok] " if ok else "[revisar] ") + name)

    root = Path(__file__).resolve().parent
    check(
        "Hyprland",
        lambda: isinstance(json.loads(run("hyprctl", "-j", "monitors")), list),
    )

    def ipc(method):
        return run(
            "quickshell",
            "-p",
            str(root / "ui/shell.qml"),
            "ipc",
            "call",
            "ambar",
            method,
        )

    def qt_versions():
        result = subprocess.run(["quickshell", "-V"], text=True, capture_output=True, timeout=6)
        banner = (result.stdout + result.stderr).strip()
        print(banner)
        return not result.returncode and "without rebuilding" not in banner

    check("Quickshell · Qt", qt_versions)
    check("Bloqueo · PAM hyprlock", lambda: any((Path(d)/"hyprlock").is_file()
          for d in ("/etc/pam.d", "/usr/lib/pam.d")))
    check("Tiempo de inactividad · hypridle", lambda: run("pgrep", "-x", "hypridle"))
    check("Audio · flock", lambda: shutil.which("flock"))
    check("Quickshell · ambar", lambda: "ambar-panels" in ipc("health"))

    def keys():
        keys = json.loads(run("hyprctl", "-j", "binds"))
        return all(
            any(
                ("ipc call ambar side " + side) in str(row.get("arg", ""))
                or (
                    str(row.get("key", "")).lower() == direction
                    and row.get("modmask") == 72
                )
                for row in keys
                if isinstance(row, dict)
            )
            for side, direction in (("1", "left"), ("2", "right"))
        )

    check("Super + Alt + Left / Right", keys)
    check("Activity · /proc", lambda: Path("/proc/self/stat").is_file())
    check(
        "Startup · systemd de usuario",
        lambda: run(
            "systemctl",
            "--user",
            "list-unit-files",
            "--no-pager",
            "--type=service",
            "--no-legend",
        ),
    )
    print("Laterales · " + preferences.load()["edgeStyle"])
    check("PipeWire Pulse · salida", lambda: run("pactl", "get-default-sink"))
    check("CAVA · notch y widgets", lambda: shutil.which("cava"))
    if {"cava", "orbit"}.intersection(preferences.load()["widgetLayout"]):
        check("CAVA · 32 bandas recibidas", lambda: "ready" in ipc("spectrum"))
    check("Fondos · FFmpeg", lambda: shutil.which("ffmpeg"))
    check(
        "Fondos · Qt Multimedia",
        lambda: Path("/usr/lib/qt6/qml/QtMultimedia/qmldir").is_file(),
    )
    print("Revisiones pendientes ·", len(issues))
    return int(bool(issues))


if __name__ == "__main__":
    sys.exit(main())
