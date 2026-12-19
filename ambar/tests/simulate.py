import os
import subprocess
import sys
import tempfile
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1]


def exercise(home):
    cfg = home / ".config"
    state = home / ".local/state"
    env = dict(
        os.environ,
        HOME=str(home),
        XDG_CONFIG_HOME=str(cfg),
        XDG_CACHE_HOME=str(home / ".cache"),
        XDG_STATE_HOME=str(state),
        XDG_DATA_HOME=str(home / ".local/share"),
        KITTY_CONFIG_DIRECTORY=str(cfg / "kitty"),
        TMPDIR=str(home),
        PYTHONDONTWRITEBYTECODE="1",
    )
    for var in ("BASH_ENV", "ENV", "CDPATH", "XDG_CONFIG_DIRS", "PYTHONSTARTUP"):
        env.pop(var, None)

    def run(*args):
        result = subprocess.run(
            args,
            cwd=SOURCE,
            env=env,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            timeout=90,
        )
        if result.returncode:
            raise SystemExit(result.stdout or f"Failed to run {args[0]}")
        return result.stdout

    def expect(condition, message):
        if not condition:
            raise SystemExit(message)

    before = {
        home / ".bashrc": b"export EXAMPLE=1\n",
        cfg / "kitty/kitty.conf": b"font_size 12\n",
        cfg / "nvim/init.lua": b"vim.g.example = true\n",
    }
    for path, data in before.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    base = cfg / "ambar"
    lua = cfg / "hypr/hyprland.lua"
    report = run("bash", "install.sh", "--check")
    expect("Plan only." in report, "The installer did not return a plan.")
    expect(not base.exists() and not lua.exists(), "Preflight wrote desktop files.")
    expect(
        all(p.read_bytes() == b for p, b in before.items()),
        "Preflight changed user files.",
    )
    print("PASS  Preflight left the sample dotfiles untouched.")
    run("bash", "install.sh", "--files-only")
    backup = Path((base / "backup").read_text())
    expect(backup.parent == state / "ambar", "Unexpected backup location.")
    expect((backup / "manifest.json").is_file(), "Missing backup manifest.")
    expect((base / "active/wallpaper.png").is_file(), "No active wallpaper.")
    expect((base / "ui/shell.qml").is_file(), "Missing Quickshell entry point.")
    expect(
        (cfg / "nvim/init.lua").read_bytes() == before[cfg / "nvim/init.lua"],
        "Neovim changed.",
    )
    print("PASS  Installed the shell and saved a snapshot under the temporary home.")
    check = run("Hyprland", "--verify-config", "-c", str(lua))
    expect("config ok" in check.lower(), check)
    print("PASS  Hyprland accepted the generated Lua configuration.")
    run(sys.executable, str(base / "restore.py"))
    expect(
        not base.exists() and not lua.exists(), "Managed configuration still present."
    )
    expect(
        all(p.read_bytes() == b for p, b in before.items()), "Restored content differs."
    )
    print("PASS  Restored all three sample files byte for byte.")


if __name__ == "__main__":
    if os.geteuid() == 0:
        raise SystemExit("Run this check as your normal user.")
    with tempfile.TemporaryDirectory(prefix="ambar-test-") as folder:
        exercise(Path(folder))
