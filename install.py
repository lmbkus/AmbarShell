import importlib.util
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
from contextlib import contextmanager
from datetime import datetime
from pathlib import Path

here = Path(__file__).resolve().parent
home = Path.home()
root = Path(os.getenv("XDG_CONFIG_HOME") or home / ".config")
state = Path(os.getenv("XDG_STATE_HOME") or home / ".local/state") / "ambar"
cache = Path(os.getenv("XDG_CACHE_HOME") or home / ".cache") / "ambar"
theme = root / "ambar"
lua = root / "hypr/hyprland.lua"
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
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        stage = Path(tmp.name)
        tmp.write(content)
    try:
        stage.chmod(mode)
        stage.replace(path)
    finally:
        stage.unlink(missing_ok=True)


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
    entries = json.loads((folder / "manifest.json").read_text())
    files = {}
    for entry in entries:
        path = Path(entry["path"])
        check_file(path)
        saved = entry["saved"]
        if saved:
            source = folder / saved
            files[path] = (source.read_bytes(), source.stat().st_mode & 0o777)
        else:
            files[path] = (None, 0)
    return files


def apply(files, new_theme, backup, validate=False, origin=None):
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
                setup_active(old, origin)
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
    )
    if result.returncode or "config ok" not in result.stdout.lower():
        print(result.stdout)
        raise SystemExit("Hyprland validation failed. Files rolled back.")
    print("Hyprland config OK")


def setup_active(old, origin=None):
    program = """import theme,sys
from pathlib import Path
old=Path(sys.argv[1])
image=old/'active/wallpaper.png'
if image.is_file() and (old/'active/source').is_file():
    path=Path((old/'active/source').read_text())
    if path.parent==Path(sys.argv[2]):
        path=theme.ROOT/path.name if theme.ROOT/path.name in theme.BUILTIN else next(iter(theme.BUILTIN))
    if path in theme.BUILTIN:theme.apply(path)
    else:theme.apply(image,path)
else:theme.change('reset')
"""
    subprocess.run(
        [sys.executable, "-B", "-c", program, str(old), str(origin or theme)],
        cwd=theme,
        check=True,
    )


def preflight():
    required = (
        "Hyprland",
        "hyprctl",
        "quickshell",
        "kitty",
        "rofi",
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
            + ". Run bash install.sh --deps-only on Arch."
        )
    print(subprocess.check_output(["Hyprland", "--version"], text=True).splitlines()[0])
    version = subprocess.run(["quickshell", "-V"], check=True, capture_output=True, text=True)
    banner = version.stdout + version.stderr
    print(banner.strip())
    if "built against Qt" in banner and "without rebuilding" in banner:
        raise SystemExit("Quickshell and Qt differ. Reinstall matching packages before updating.")
    for binary in ("flock", "wpctl", "brightnessctl", "makoctl"):
        if not shutil.which(binary):
            raise SystemExit(f"Missing {binary}. Run bash install.sh --deps-only first.")
    for name in (
        "hyprland.lua",
        "ambar/ambient.py",
        "ambar/ui/Analog.qml",
        "ambar/ui/Design.qml",
        "ambar/ui/Glance.qml",
        "ambar/preset/idle.conf",
        "ambar/locker.py",
        "ambar/locker/shell.qml",
        "ambar/ui/ClockFace.qml",
        "ambar/ui/Spectrum.qml",
        "ambar/preset/cava-widgets.conf",
        "ambar/ui/LockView.qml",
        "ambar/ui/DesktopWidgets.qml",
        "ambar/ui/WidgetCatalog.js",
        "ambar/ui/Carousel.qml",
        "ambar/desktools.py",
        "ambar/diagnostico.py",
        "ambar/ui/DeskButton.qml",
        "ambar/ui/EdgeHandle.qml",
        "ambar/ui/EdgePane.qml",
        "ambar/ui/EdgeWindow.qml",
        "ambar/ui/DeskBridge.qml",
        "ambar/ui/SidePanel.qml",
        "ambar/ui/TaskView.qml",
        "ambar/ui/Pad.qml",
        "ambar/liveframes.py",
        "ambar/importvideo.py",
        "ambar/ui/SoftwareWall.qml",
        "ambar/ui/LiveWall.qml",
        "ambar/ui/Agenda.qml",
        "ambar/ui/Surface.qml",
        "ambar/ui/NotchLabel.qml",
        "ambar/ui/NotchIcon.qml",
        "ambar/ui/NotchHit.qml",
        "ambar/ui/NotchCapsule.qml",
        "ambar/ui/NotchButton.qml",
        "ambar/ui/NotchMeter.qml",
        "ambar/ui/Wallpaper.qml",
        "ambar/ui/shell.qml",
        "ambar/bridge.webp",
        "ambar/ink.webp",
        "ambar/dahlias.webp",
        "ambar/crimson.webp",
        "ambar/ui/Session.qml",
        "ambar/preset/rofi.rasi",
        "ambar/preset/bridge.json",
        "ambar/preset/ink.json",
        "ambar/preset/dahlias.json",
        "ambar/preset/crimson.json",
        "ambar/theme.py",
        "ambar/control.py",
        "ambar/recorder.py",
        "ambar/preferences.py",
        "ambar/preset/palettes.json",
        "ambar/ui/Settings.qml",
        "ambar/ui/Drawer.qml",
        "ambar/status.py",
        "ambar/prompt.bash",
        "ambar/menu.bash",
        "ambar/picker.py",
        "ambar/connections.py",
        "ambar/preset/picker.rasi",
        "ambar/preset/lock.conf",
        "ambar/preset/mako",
        "ambar/idle.conf",
        "ambar/kitty.conf",
        "ambar/init.lua",
        "ambar/shortcuts.txt",
    ):
        if not (here / name).is_file():
            raise SystemExit("Extract the full archive. Missing " + name)
    subprocess.run(["bash", "-n", str(here / "ambar/prompt.bash")], check=True)
    for p in (here / "ambar").glob("*.py"):
        compile(p.read_text(), p.name, "exec")
    subprocess.run(["bash", "-n", str(here / "ambar/menu.bash")], check=True)
    with tempfile.TemporaryDirectory() as tmp:
        conf = Path(tmp) / "ambar/active"
        conf.mkdir(parents=True)
        (conf / "colors.lua").write_text(
            'return {amber="rgb(ffb460)",ember="rgb(ff895c)",line="rgb(514039)"}'
        )
        (conf / "desktop.lua").write_text(
            'return {windows="glide",spaces="slide",corners=15,border=2,blur=true}\n'
        )
        cmd = ["Hyprland", "--verify-config", "-c", str(here / "hyprland.lua")]
        result = subprocess.run(
            cmd,
            env={**os.environ, "XDG_CONFIG_HOME": tmp},
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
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
    if not shutil.which("cava"):
        print("The music bars in the notch, CAVA and Orbit need cava.")
    if not shutil.which("fastfetch"):
        print("Fastfetch is missing. Install fastfetch for the themed skyline.")


def installed_name():
    config = b"\n".join(
        line for line in read(lua).splitlines() if not line.lstrip().startswith(b"--")
    )
    names = set(re.findall(rb"/(ambar(?:-[a-z0-9-]+)?)/control\.py", config))
    if len(names) > 1:
        raise SystemExit(
            f"Multiple Ambar controllers in {lua}. Check the startup command."
        )
    if not names or theme.name.encode() in names:
        return theme.name
    name = names.pop().decode()
    source = root / name
    if not all(
        (source / p).is_file() for p in ("backup", "restore.py", "ui/shell.qml")
    ):
        return theme.name
    marker = Path(read(source / "backup").decode())
    if marker.parent != state.parent / name or not (marker / "manifest.json").is_file():
        raise SystemExit(
            f"Check the Ambar backup pointer in {source} before installing."
        )
    if here.is_relative_to(source):
        raise SystemExit("Extract the project outside the installed directory.")
    return name


def check_directory(path):
    if not path.is_absolute() or path.is_symlink():
        raise SystemExit(f"Expected an absolute directory without a symlink at {path}.")
    if path.exists() and (not path.is_dir() or path.stat().st_uid != os.getuid()):
        raise SystemExit(f"Expected a directory owned by your account at {path}.")


def directory_moves(name, reverse=False):
    if name == theme.name:
        return []
    if not re.fullmatch(r"ambar-[a-z0-9-]+", name):
        raise SystemExit("Invalid configuration directory name.")
    moves = []
    for target in dict.fromkeys((theme, state, cache)):
        src, dst = target.with_name(name), target
        if reverse:
            src, dst = dst, src
        check_directory(src)
        check_directory(dst)
        if not reverse and (here.is_relative_to(src) or here.is_relative_to(dst)):
            raise SystemExit("Extract the project outside the managed directories.")
        if not src.exists():
            continue
        if reverse and dst.exists():
            raise SystemExit(
                f"Restore destination already exists: {dst}. Keep both paths intact."
            )
        moves.append((src, dst))
    return moves


def preserve_destinations(name):
    if name == theme.name:
        return []
    suffix = secrets.token_hex(6)
    preserved = []
    for path in dict.fromkeys((theme, state, cache)):
        if not path.exists():
            continue
        saved = path.with_name(f"ambar-preserved-{suffix}")
        if saved.exists() or saved.is_symlink():
            raise SystemExit(f"Preservation path already exists: {saved}")
        preserved.append((path, saved))
    return preserved


def preserved_moves(backup, name):
    manifest = backup / "preserved.json"
    if not manifest.exists():
        return []
    records = json.loads(read(manifest))
    if name == theme.name or not isinstance(records, dict):
        raise SystemExit(f"Invalid restoration record: {manifest}")
    moves = []
    for location, folder in records.items():
        path = Path(location)
        if path not in (theme, state, cache) or not re.fullmatch(
            r"ambar-preserved-[0-9a-f]{12}", folder
        ):
            raise SystemExit(f"Invalid preservation path in {manifest}")
        saved = path.with_name(folder)
        check_directory(saved)
        if not saved.exists():
            if path == cache and path not in (theme, state):
                print("Preserved cache no longer available:", saved)
                continue
            raise SystemExit(f"Missing preserved directory: {saved}. Nothing changed.")
        moves.append((saved, path))
    return moves


@contextmanager
def relocate(moves):
    done = []
    try:
        for src, dst in moves:
            check_directory(src)
            if dst.exists() or dst.is_symlink():
                raise SystemExit(f"Destination appeared during installation: {dst}")
            src.rename(dst)
            done.append((src, dst))
        yield
    except BaseException:
        for src, dst in reversed(done):
            dst.rename(src)
        raise


def extensions(origin):
    updated = {}

    def original(block):
        return block.replace(b"/ambar/", b"/" + origin.name.encode() + b"/")

    def hook(path, block, old_block=None, default=b""):
        data = read(path)
        old = old_block or original(block)
        if origin != theme and old != block and old in data:
            data = data.replace(old, b"" if block in data else block)
            updated[path] = data
        if block not in data:
            data = data or default
            updated[path] = (
                data
                + (b"\n" if data and not data.endswith(b"\n") else b"")
                + block
                + b"\n"
            )

    apps = Path(os.getenv("XDG_DATA_HOME") or home / ".local/share") / "applications"
    launcher = apps / "ambar-dolphin.desktop"
    if re.fullmatch(r"[\w./ +\-]+", str(theme)) and not launcher.is_symlink():
        entry = (
            "[Desktop Entry]\nType=Application\nName=Ambar Files\n"
            "GenericName=Dolphin File Manager\nIcon=system-file-manager\n"
            f'Exec=/usr/bin/python3 "{theme}/control.py" files\n'
            "Terminal=false\nCategories=Utility;FileManager;\n"
        ).encode()
        if not launcher.exists() or read(launcher) in (entry, original(entry)):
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
            or read(native) in (native_entry, original(native_entry))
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
            not settings.exists() or read(settings) in (entry, original(entry))
        ):
            updated[settings] = entry

    for path, block in scripts.items():
        old_block = None
        if not block:
            block = "include " + os.path.relpath(theme / "kitty.conf", path.parent)
            old_block = (
                "include " + os.path.relpath(origin / "kitty.conf", path.parent)
            ).encode()
        if path.is_symlink():
            print("Preserved symlink at", path, "Add this manually if needed:", block)
            continue
        hook(path, block.encode(), old_block)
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
        if not prev or prev == original(nvim_hook.encode()):
            updated[nvim] = nvim_hook.encode()
        elif b"ambar/init.lua" not in prev:
            print("Keeping your Neovim config. Try nvim -u", theme / "init.lua")
    return updated


def retire_previous_filter():
    unit = "ambar-equalizer.service"
    old = state / "desk" / "eq.json"
    if not old.is_file() or old.is_symlink():
        return
    try:
        saved = json.loads(old.read_text())
        if not isinstance(saved, dict) or saved.get("unit") != unit:
            return

        def query(*args):
            return subprocess.run(
                args, capture_output=True, text=True, timeout=4, check=True
            ).stdout.strip()

        if query(
            "systemctl", "--user", "show", unit, "-p", "ActiveState", "--value"
        ) not in ("active", "activating"):
            return
        if (
            query("systemctl", "--user", "show", unit, "-p", "Transient", "--value")
            != "yes"
        ):
            return
        if query("pactl", "get-default-sink") == "ambar_eq_live":
            master = saved.get("master")
            devices = [
                line.split()[1]
                for line in query("pactl", "list", "short", "sinks").splitlines()
                if len(line.split()) >= 2
            ]
            if (
                master in devices
                and master not in ("ambar_eq_live", "ambar_eq")
                and not master.startswith("-")
            ):
                query("pactl", "set-default-sink", master)
        query("systemctl", "--user", "stop", unit)
        print("Stopped the old Ambar audio filter.")
    except (OSError, ValueError, subprocess.SubprocessError):
        print(
            "Could not verify the old audio filter. Check your output with Super + Alt + O after login."
        )


def install():
    preflight()
    if theme.exists() and not (
        (theme / "backup").is_file() and (theme / "restore.py").is_file()
    ):
        raise SystemExit(
            f"Unrecognized folder at {theme}. Move it aside before installing."
        )
    if here.is_relative_to(theme):
        raise SystemExit("Extract the project outside the destination first.")
    check_file(lua)
    name = installed_name()
    moves = directory_moves(name)
    preserved = preserve_destinations(name)
    existing = theme.exists()
    desired = (here / "hyprland.lua").read_bytes()
    shell_only = "--shell-only" in sys.argv
    if shell_only:
        if not existing or name != theme.name or moves or preserved or not (theme / "ui/shell.qml").is_file():
            raise SystemExit("Shell-only mode needs an existing installation in the ambar folder.")
        if not lua.is_file() or b"/ambar/control.py" not in read(lua):
            raise SystemExit("Could not confirm the Ambar startup command in Hyprland Lua.")
        targets = {}
    else:
        targets = {lua: desired, **extensions(root / name)}
    print("Preflight OK")
    print("ambar • managed files")
    if preserved:
        print("Use the setup referenced by Hyprland:", root / name)
        print("Keep existing directories separate. No settings will be merged.")
        for src, dst in preserved:
            print(
                "Preserve",
                src,
                "->",
                dst.with_name("ambar-preserved-*") if "--check" in sys.argv else dst,
            )
    for src, dst in moves:
        print("Move", src, "->", dst)
    for path in [theme, *targets]:
        print("Replace" if path.exists() else "Create", path)
    if "--check" in sys.argv:
        print("Plan only. No files changed.")
        return
    if shell_only:
        print("Updating Ambar only. Existing Hyprland and application configuration files will stay in place.")
    elif existing or lua.exists():
        print(
            "A snapshot will be saved before replacing the shell and Hyprland Lua file."
        )
        if not sys.stdin.isatty() or input(
            "Install Ambar defaults? [y/N] "
        ).strip().lower() not in {"y", "yes"}:
            raise SystemExit("Cancelled. No dotfiles changed.")
    files = {
        p: (v, p.stat().st_mode & 0o777 if p.exists() else 0o600)
        for p, v in targets.items()
    }
    with relocate(preserved + moves):
        backup = install_files(files, name, preserved)
    if not shell_only:
        retire_previous_filter()
    print("Ambar installed. Backup:", backup)
    print("Log out and select Hyprland, or run start-hyprland from a TTY.")
    print(
        "Super + Shift + A  ·  Notch     Super + P  ·  Wallpapers     Super + F1  ·  Help"
    )
    print("Rollback: python3", theme / "restore.py")


def install_files(files, name, preserved):
    state.mkdir(parents=True, exist_ok=True)
    root.mkdir(parents=True, exist_ok=True)
    backup = workspace(state)
    if name != theme.name:
        (backup / "origin").write_text(name)
    if preserved:
        (backup / "preserved.json").write_text(
            json.dumps({str(src): dst.name for src, dst in preserved}, indent=2)
        )
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        staged = Path(tmp) / "files"
        shutil.copytree(
            here / "ambar",
            staged,
            ignore=shutil.ignore_patterns(
                "__pycache__", "active", ".theme-*", ".write", "*.pyc"
            ),
        )
        shutil.copyfile(__file__, staged / "restore.py")
        (staged / "backup").write_text(str(backup))
        idle = staged / "idle.conf"
        idle.write_text(idle.read_text().replace("AMBAR_DIR", str(theme)))
        apply(files, staged, backup, True, root / name)
    return backup


def restore():
    backup = Path((theme / "backup").read_text())
    if backup.parent != state or not backup.is_dir():
        raise SystemExit("Invalid backup location.")
    files = load_snapshot(backup)
    origin = backup / "origin"
    name = origin.read_text() if origin.is_file() else theme.name
    moves = directory_moves(name, reverse=True)
    moves.extend(preserved_moves(backup, name))
    archive = workspace(backup)
    apply(files, backup / "ambar", archive)
    if moves:
        try:
            with relocate(moves):
                pass
        except BaseException:
            apply(load_snapshot(archive), archive / "ambar", workspace(archive))
            raise
        archive = state.parent / name / archive.relative_to(state)
    print("Restored. Start a fresh session. Current files archived under", archive)


if __name__ == "__main__":
    if os.geteuid() == 0:
        raise SystemExit("Run as your regular user, without sudo.")
    if theme.is_symlink() or not root.is_absolute() or not state.is_absolute():
        raise SystemExit("Expected absolute XDG paths and a regular theme directory.")
    os.umask(0o077)
    if Path(__file__).name == "restore.py":
        restore()
    else:
        install()
