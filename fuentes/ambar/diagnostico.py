import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import preferences


def run(*args):
    return subprocess.run(
        args, capture_output=True, text=True, check=True, timeout=6
    ).stdout.strip()


def quickshell_probe():
    with tempfile.TemporaryDirectory(prefix="ambar-qt-") as work:
        folder = Path(work)
        (folder / "run").mkdir(mode=0o700)
        probe = folder / "shell.qml"
        probe.write_text("""import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.Pam

ShellRoot {
    Component.onCompleted: {
        console.info("AMBAR_QT_READY");
        Qt.callLater(Qt.quit);
    }
}
""")
        env = {
            key: value for key, value in os.environ.items()
            if key not in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE",
                           "DBUS_SESSION_BUS_ADDRESS", "QT_STYLE_OVERRIDE")
        }
        env.update(
            XDG_CONFIG_HOME=work, XDG_STATE_HOME=work, XDG_CACHE_HOME=work,
            XDG_DATA_HOME=work, XDG_RUNTIME_DIR=str(folder / "run"),
            QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
            QT_QPA_PLATFORMTHEME="generic", QT_QUICK_CONTROLS_STYLE="Basic",
            QT_NO_XDG_DESKTOP_PORTAL="1",
        )
        result = subprocess.run(
            ["quickshell", "--no-color", "-p", probe], env=env, text=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=12,
        )
        if result.returncode or "AMBAR_QT_READY" not in result.stdout:
            raise ValueError("Quickshell no pudo cargar los módulos de Ambar.\n" + result.stdout)
        for line in result.stdout.splitlines():
            if "built against Qt" in line:
                clean = re.sub(r"\x1b\[[0-9;]*m", "", line).strip()
                return clean.removeprefix("WARN:").strip()
        return ""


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
        print(run("quickshell", "-V"))
        warning = quickshell_probe()
        if warning:
            print(warning)
        return not warning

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
    def spectrum():
        state = ipc("spectrum")
        if state == "off":
            print("CAVA en reposo. Reproducí una pista o activá un widget para medir las bandas.")
        return state in ("off", "ready")

    check("CAVA · estado del visualizador", spectrum)
    check("Fondos · FFmpeg", lambda: shutil.which("ffmpeg"))
    check(
        "Fondos · Qt Multimedia",
        lambda: Path("/usr/lib/qt6/qml/QtMultimedia/qmldir").is_file(),
    )
    print("Revisiones pendientes ·", len(issues))
    return int(bool(issues))


if __name__ == "__main__":
    sys.exit(main())
