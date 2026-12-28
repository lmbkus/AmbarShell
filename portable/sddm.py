import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

SOURCES = Path(__file__).resolve().parents[1] / "fuentes"
COMPONENTS = (
    "AmbarPanel.qml", "AmbarHorizon.qml", "AmbarSelect.qml",
    "Emblem.qml", "AmbarGlyphs.js", "AmbarInk.js", "Motion.js",
)
THEMES = Path("usr/share/sddm/themes")
SELECTION = "zzzz-ambar-shell.conf"
MANAGED = re.compile(rb"\[Theme\]\nCurrent=ambar-shell-[0-9a-f]{16}\n")


def theme_files():
    files = {name: SOURCES / "sddm/ambar" / name for name in ("Main.qml", "metadata.desktop")}
    files.update({name: SOURCES / "ambar/ui" / name for name in COMPONENTS})
    files["bridge.webp"] = SOURCES / "ambar/bridge.webp"
    data = {name: path.read_bytes() for name, path in files.items()}
    palette = json.loads((SOURCES / "ambar/preset/bridge.json").read_text())
    data["BridgePalette.js"] = (".pragma library\nfunction colors() { return "
                                + json.dumps(palette) + "; }\n").encode()
    return data


def write_theme(destination, data):
    destination.mkdir(mode=0o755)
    destination.chmod(0o755)
    for name, content in data.items():
        path = destination / name
        path.write_bytes(content)
        path.chmod(0o644)


def theme_settings(path):
    section = ""
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if line.startswith("["):
            section = line
        elif section == "[Theme]" and "=" in line:
            key, value = line.split("=", 1)
            yield key.strip(), value.strip()


def verify_selection(root, target):
    main = root / "etc/sddm.conf"
    directory = "/" + str(THEMES)
    files = [*sorted((root / "usr/lib/sddm/sddm.conf.d").glob("*.conf")),
             *sorted(target.parent.glob("*.conf")), main]
    for path in files:
        if path == target or not path.is_file():
            continue
        for key, value in theme_settings(path):
            if key == "Current" and (path == main or path.parent == target.parent and path.name > target.name):
                raise ValueError(f"SDDM tiene una selección de tema en {path}. Revisá esa entrada para aplicar Ambar.")
            if key == "ThemeDir":
                directory = value
    if directory.rstrip("/") != "/" + str(THEMES):
        raise ValueError(f"SDDM usa una carpeta de temas personalizada: {directory}")


def configure(root, restore=False):
    config = root / "etc/sddm.conf.d"
    config.mkdir(mode=0o755, parents=True, exist_ok=True)
    with (config / ".ambar-shell.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        target = config / SELECTION
        if target.is_symlink() or (target.exists() and not MANAGED.fullmatch(target.read_bytes())):
            raise ValueError(f"Se conserva el archivo personalizado {target}")
        if restore:
            target.unlink(missing_ok=True)
            print("Selección de Ambar retirada. SDDM usará su configuración anterior.")
            return
        verify_selection(root, target)

        data = theme_files()
        digest = hashlib.sha256()
        for name, content in sorted(data.items()):
            digest.update(name.encode() + b"\0" + hashlib.sha256(content).digest())
        themes = root / THEMES
        destination = themes / ("ambar-shell-" + digest.hexdigest()[:16])
        if destination.is_symlink():
            raise ValueError(f"Enlace inesperado: {destination}")
        if destination.exists():
            if (
                not destination.is_dir() or set(p.name for p in destination.iterdir()) != set(data)
                or any((destination / name).is_symlink() or (destination / name).read_bytes() != content
                       for name, content in data.items())
            ):
                raise ValueError(f"Se conserva el tema modificado en {destination}")
        else:
            with tempfile.TemporaryDirectory(dir=themes) as tmp:
                stage = Path(tmp) / "theme"
                write_theme(stage, data)
                stage.rename(destination)
        with tempfile.TemporaryDirectory(dir=config) as tmp:
            entry = Path(tmp) / "theme.conf"
            entry.write_text(f"[Theme]\nCurrent={destination.name}\n")
            entry.replace(target)
    print(f"Tema de SDDM instalado en {destination}. Se verá en el próximo inicio de SDDM.")


def main(mode):
    if mode == "--preview-sddm":
        greeter = shutil.which("sddm-greeter-qt6")
        if not greeter:
            raise ValueError("Falta sddm-greeter-qt6. En Arch Linux viene con el paquete sddm.")
        with tempfile.TemporaryDirectory() as tmp:
            preview = Path(tmp) / "ambar"
            write_theme(preview, theme_files())
            return subprocess.run([greeter, "--test-mode", "--theme", preview]).returncode
    if os.geteuid() or mode not in ("--sddm", "--restore-sddm"):
        raise ValueError("Usá bash Instalar.sh --sddm o --restore-sddm.")
    os.umask(0o022)
    configure(Path("/"), restore=mode == "--restore-sddm")
    return 0


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2:
            raise ValueError("Indicá un modo de SDDM.")
        sys.exit(main(sys.argv[1]))
    except (OSError, ValueError) as error:
        raise SystemExit(str(error)) from error
