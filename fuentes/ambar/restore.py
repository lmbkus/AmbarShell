import filecmp
import importlib.util
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime
from pathlib import Path

import preferences
from diagnostico import quickshell_probe
from storage import write_file

here = Path(__file__).resolve().parent.parent
home = Path.home()
root = Path(os.getenv("XDG_CONFIG_HOME") or home / ".config")
state = Path(os.getenv("XDG_STATE_HOME") or home / ".local/state") / "ambar"
theme = root / "ambar"
lua = root / "hypr/hyprland.lua"
manifest = here.parent / "portable/files.txt"
apps = Path(os.getenv("XDG_DATA_HOME") or home / ".local/share") / "applications"
launchers = ("ambar-dolphin.desktop", "org.kde.dolphin.desktop", "ambar-settings.desktop")
scripts = {
    home
    / ".bashrc": '[ ! -r "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/prompt.bash" ] || source "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/prompt.bash"',
    Path(os.getenv("KITTY_CONFIG_DIRECTORY") or root / "kitty") / "kitty.conf": "",
}
vim_hook = """let s:ambarfile = (empty($XDG_CONFIG_HOME) ? expand('~/.config') : $XDG_CONFIG_HOME) . '/ambar/sunset.vim'
if filereadable(s:ambarfile)
  execute 'source ' . fnameescape(s:ambarfile)
endif"""
nvim_hook = """local dir = os.getenv('XDG_CONFIG_HOME')
if not dir or dir=='' then dir=vim.fn.expand('~/.config') end
dofile(dir .. '/ambar/init.lua')
"""


def check_file(path):
    if (
        not path.is_absolute()
        or path.is_symlink()
        or (path.exists() and not path.is_file())
    ):
        raise SystemExit(f"Expected a regular file at {path}. Nothing was overwritten.")
    if path.exists() and path.stat().st_uid != os.getuid():
        raise SystemExit(f"Your account does not own {path}.")


def read(path):
    check_file(path)
    return path.read_bytes() if path.exists() else b""


def write(path, content, mode):
    check_file(path)
    if content is None:
        path.unlink(missing_ok=True)
        return
    write_file(path, content, mode=mode)


def workspace(directory):
    return Path(
        tempfile.mkdtemp(
            prefix=datetime.now().strftime("%Y%m%d-%H%M%S-"), dir=directory
        )
    )


def snapshot(paths, folder):
    entries = []
    for i, path in enumerate(paths):
        check_file(path)
        saved = None
        if path.is_file():
            saved = f"file-{i}"
            shutil.copy2(path, folder / saved)
        entries.append({"path": str(path), "saved": saved})
    if theme.exists():
        shutil.copytree(theme, folder / "ambar", symlinks=True)
    (folder / "manifest.json").write_text(json.dumps(entries, indent=2))


def load_snapshot(folder):
    check_file(folder / "manifest.json")
    entries = json.loads((folder / "manifest.json").read_text())
    managed = {lua, *scripts, home / ".vimrc", root / "nvim/init.lua"}
    managed.update(apps / name for name in launchers)
    files = {}
    for index, entry in enumerate(entries):
        path = Path(entry["path"])
        saved = entry["saved"]
        if path not in managed or path in files or saved not in (None, f"file-{index}"):
            raise ValueError(f"El respaldo contiene una ruta inesperada: {path}")
        check_file(path)
        if saved:
            source = folder / saved
            check_file(source)
            files[path] = (source.read_bytes(), source.stat().st_mode & 0o777)
        else:
            files[path] = (None, 0)
    return files


def apply(files, new_theme, backup, validate=False):
    snapshot(files, backup)
    previous = load_snapshot(backup)

    with tempfile.TemporaryDirectory(prefix=".ambar-", dir=root) as tmp:
        old = Path(tmp) / "previous"
        staged = Path(tmp) / "next"
        if new_theme.is_dir():
            shutil.copytree(new_theme, staged, symlinks=True)

        if theme.exists():
            theme.rename(old)
        try:
            if staged.exists():
                staged.rename(theme)
            if validate:
                setup_active(old)
            for path, (content, mode) in files.items():
                write(path, content, mode)
            if validate:
                verify(lua)
        except BaseException:
            if theme.exists():
                theme.rename(Path(tmp) / "failed")
            if old.exists():
                old.rename(theme)
            for path, (content, mode) in previous.items():
                write(path, content, mode)
            raise


def verify(path):
    result = subprocess.run(
        ["Hyprland", "--verify-config", "-c", str(path)],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=20,
    )
    if result.returncode or "config ok" not in result.stdout.lower():
        print(result.stdout)
        raise SystemExit("Hyprland validation failed. Files rolled back.")
    print("Hyprland config OK")


def setup_active(old):
    program = """import sys
from pathlib import Path

import theme

old = Path(sys.argv[1]) / "active"
if (old / "source").is_file() and (old / "wallpaper.png").is_file():
    source = Path((old / "source").read_text())
    if source in theme.BUILTIN:
        theme.apply(source)
    else:
        theme.apply(old / "wallpaper.png", source)
else:
    theme.change("reset")
"""
    subprocess.run(
        [sys.executable, "-B", "-c", program, str(old)], cwd=theme, check=True
    )


def release_paths():
    return [Path(name) for name in manifest.read_text().splitlines()]


def preflight():
    if not sys.platform.startswith("linux") or sys.version_info < (3, 10):
        raise SystemExit("Se requiere Linux y Python 3.10 o posterior.")
    required = (
        "Hyprland",
        "hyprctl",
        "flock",
        "wpctl",
        "makoctl",
        "pgrep",
        "dbus-update-activation-environment",
        "quickshell",
        "kitty",
        "less",
        "pavucontrol",
        "bash",
        "hyprlock",
        "hypridle",
        "mako",
    )
    missing = [x for x in required if not shutil.which(x)]
    if not importlib.util.find_spec("PIL"):
        missing.append("python-pillow")
    if missing:
        raise SystemExit(
            "Missing "
            + ", ".join(missing)
            + ". En Arch usá --packages. En otras distribuciones instalá los equivalentes."
        )
    print(subprocess.check_output(["Hyprland", "--version"], text=True, timeout=10).splitlines()[0])
    version = subprocess.run(["quickshell", "-V"], check=True, capture_output=True, text=True, timeout=10)
    banner = version.stdout + version.stderr
    print(banner.strip())
    for path in release_paths():
        source = here / path
        if path.is_absolute() or ".." in path.parts or not source.is_file() or source.is_symlink():
            raise SystemExit(f"Falta un componente del instalador: {path}")
    subprocess.run(["bash", "-n", str(here / "ambar/prompt.bash")], check=True)
    for p in (here / "ambar").glob("*.py"):
        compile(p.read_text(), p.name, "exec")
    warning = quickshell_probe()
    if warning:
        print("Aviso de compatibilidad de Quickshell:", warning)
    print("Módulos de Quickshell y Qt disponibles.")
    with tempfile.TemporaryDirectory() as tmp:
        conf = Path(tmp) / "ambar/active"
        conf.mkdir(parents=True)
        (conf / "colors.lua").write_text(
            'return {amber="rgb(ffb460)",ember="rgb(ff895c)",line="rgb(514039)"}'
        )
        (conf / "desktop.lua").write_text(
            'return {windows="glide",spaces="slide",corners=15,border=2,blur=true}\n'
        )
        cmd = ["Hyprland", "--verify-config", "-c", str(here / "hypr/hyprland.lua")]
        result = subprocess.run(
            cmd,
            env={**os.environ, "XDG_CONFIG_HOME": tmp},
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            timeout=20,
        )
        if result.returncode or "config ok" not in result.stdout.lower():
            raise SystemExit(result.stdout)
    optional = [
        x
        for x in ("wf-recorder", "slurp", "pactl", "ffprobe", "ffmpeg")
        if not shutil.which(x)
    ]
    if optional:
        print("Recording tools missing:", ", ".join(optional))
    if not shutil.which("brightnessctl"):
        print("Sin brightnessctl. Los controles de brillo se ocultan si no hay retroiluminación.")
    if not shutil.which("cava"):
        print("El visualizador del notch y los widgets CAVA y Orbit necesitan el paquete cava.")
    if not shutil.which("fastfetch"):
        print("Fastfetch is missing. Install fastfetch for the themed skyline.")


def extensions():
    updated = {}

    def hook(path, block, default=b""):
        data = read(path)
        if block not in data:
            data = data or default
            newline = b"\n" if data and not data.endswith(b"\n") else b""
            updated[path] = data + newline + block + b"\n"

    launcher = apps / "ambar-dolphin.desktop"
    if re.fullmatch(r"[\w./ +\-]+", str(theme)) and not launcher.is_symlink():
        entry = (
            "[Desktop Entry]\nType=Application\nName=Ambar Files\n"
            "GenericName=Dolphin File Manager\nIcon=system-file-manager\n"
            f'Exec=/usr/bin/python3 "{theme}/control.py" files\n'
            "Terminal=false\nCategories=Utility;FileManager;\n"
        ).encode()
        if not launcher.exists() or read(launcher) == entry:
            updated[launcher] = entry
        native = apps / "org.kde.dolphin.desktop"
        native_entry = (
            "[Desktop Entry]\nType=Application\nName=Dolphin\nGenericName=File Manager\n"
            "Icon=org.kde.dolphin\nTerminal=false\nDBusActivatable=false\n"
            "MimeType=inode/directory;\nCategories=Qt;KDE;System;FileTools;FileManager;\n"
            "StartupWMClass=dolphin\nX-Ambar-Managed=true\n"
            f'Exec=/usr/bin/python3 "{theme}/control.py" files %U\n'
        ).encode()
        if not native.is_symlink() and (
            not native.exists()
            or read(native) == native_entry
        ):
            updated[native] = native_entry
        else:
            print("Keeping your custom Dolphin launcher:", native)
        settings = apps / "ambar-settings.desktop"
        entry = (
            "[Desktop Entry]\nType=Application\nName=Ambar Settings\n"
            "GenericName=Shell Settings\nIcon=preferences-system\n"
            f'Exec=/usr/bin/python3 "{theme}/control.py" settings\n'
            "Terminal=false\nCategories=Settings;DesktopSettings;\n"
        ).encode()
        if not settings.is_symlink() and (
            not settings.exists() or read(settings) == entry
        ):
            updated[settings] = entry

    for path, block in scripts.items():
        if not block:
            block = "include " + os.path.relpath(theme / "kitty.conf", path.parent)
        if path.is_symlink():
            print("Preserved symlink at", path, "Add this manually if needed:", block)
            continue
        hook(path, block.encode())
    vim = home / ".vimrc"
    if not vim.is_symlink() and not (home / ".vim/vimrc").exists():
        hook(
            vim,
            vim_hook.encode(),
            default=b"set nocompatible\nfiletype plugin indent on\nset number\n",
        )
    nvim = root / "nvim/init.lua"
    if (
        not nvim.is_symlink()
        and not nvim.with_suffix(".vim").exists()
        and not nvim.with_suffix(".vim").is_symlink()
    ):
        prev = read(nvim)
        if not prev:
            updated[nvim] = nvim_hook.encode()
        elif b"ambar/init.lua" not in prev:
            print("Keeping your Neovim config. Try nvim -u", theme / "init.lua")
    return updated


def checked_backup(value):
    folder = Path(value.strip())
    if folder.parent != state or folder.is_symlink() or not folder.is_dir():
        raise ValueError(f"El respaldo debe estar en {state}")
    if (folder / "ambar").is_symlink():
        raise ValueError(f"El respaldo contiene un enlace inesperado: {folder / 'ambar'}")
    return folder


def install(mode):
    preflight()
    existing = theme.is_dir()
    if theme.exists() and not (
        existing and (theme / "ui/shell.qml").is_file() and (theme / "control.py").is_file()
    ):
        raise ValueError(f"La carpeta {theme} no parece una instalación de Ambar.")
    if mode == "--update" and not existing:
        raise ValueError(f"No hay una instalación para actualizar en {theme}. Usá --install.")
    if here.is_relative_to(theme) or theme.is_relative_to(here):
        raise ValueError("Extraé el instalador fuera de la carpeta de destino.")
    desired = (here / "hypr/hyprland.lua").read_bytes()
    local_lua = read(lua)
    sources = [path for path in release_paths() if path.parts[0] == "ambar"]
    original = theme / "install-backup"
    first = None
    if original.exists():
        previous = Path(read(original).decode().strip())
        if previous.parent == state and (previous.exists() or previous.is_symlink()):
            first = checked_backup(str(previous))
        else:
            print("El respaldo original no está en este perfil. Se creará un respaldo local "
                  "y --uninstall volverá al estado anterior a esta actualización.")
    if (
        mode == "--install" and first is not None and local_lua == desired
        and all(
            (root / path).is_file() and not (root / path).is_symlink()
            and filecmp.cmp(here / path, root / path, shallow=False)
            for path in sources
        )
    ):
        print("La edición limpia de Ambar ya está instalada.")
        return
    targets = {lua: desired, **extensions()}
    print("Archivos que se van a instalar con respaldo previo")
    for path in (theme, *targets):
        print("Reemplazar" if path.exists() else "Crear", path)
    if mode == "--check":
        return
    if existing or lua.exists():
        if not sys.stdin.isatty() or input(
            "Confirmá el reemplazo de Ambar y Hyprland con respaldo. [s/N] "
        ).strip().lower() not in {"s", "sí", "si", "y", "yes"}:
            raise SystemExit("Instalación cancelada.")

    files = {}
    for path, content in targets.items():
        if not path.exists() or read(path) != content:
            files[path] = (content, path.stat().st_mode & 0o777 if path.exists() else 0o600)
    root.mkdir(parents=True, exist_ok=True)
    state.mkdir(parents=True, exist_ok=True)
    backup = workspace(state)
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        staged = Path(tmp) / "files"
        for path in sources:
            dest = staged / path.relative_to("ambar")
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(here / path, dest)
        (staged / "backup").write_text(str(backup))
        (staged / "install-backup").write_text(str(first or backup))
        (staged / "idle.conf").write_text(preferences.idle_config(theme, preferences.load()))
        apply(files, staged, backup, True)
    print(f"Respaldo: {backup}")
    print("Ambar instalado. Iniciá una sesión de Hyprland.")
    print("Super + R · Aplicaciones    Super + , · Ajustes    Super + F1 · Atajos")


def restore(value=None):
    backup = checked_backup(value if value else read(theme / "install-backup").decode())
    files = load_snapshot(backup)
    archive = workspace(state)
    apply(files, backup / "ambar", archive)
    print(f"Configuración restaurada. Respaldo de los archivos reemplazados: {archive}")


def main():
    if os.geteuid() == 0:
        raise SystemExit("Ejecutá el instalador desde tu usuario normal, sin sudo.")
    if theme.is_symlink() or not root.is_absolute() or not state.is_absolute():
        raise ValueError("Se requieren rutas XDG absolutas y una carpeta de Ambar sin enlaces.")
    if state.resolve().is_relative_to(theme.resolve()) or theme.resolve().is_relative_to(state.resolve()):
        raise ValueError("La carpeta de estado y la configuración de Ambar deben estar separadas.")
    os.umask(0o077)
    args = sys.argv[1:]
    if not args and Path(__file__).resolve().parent == theme.resolve():
        args = ["--uninstall"]
    if args == ["--check"]:
        install(args[0])
        return
    valid = args in (["--install"], ["--update"], ["--uninstall"])
    if not valid and not (len(args) == 2 and args[0] == "--restore"):
        raise SystemExit("Usá el instalador de Ambar para instalar o restaurar.")
    state.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (state.parent / ".ambar-instalar.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args[0] in ("--install", "--update"):
            install(args[0])
        else:
            restore(args[1] if len(args) == 2 else None)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        raise SystemExit(str(error)) from error
