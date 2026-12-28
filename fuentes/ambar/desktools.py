import configparser
import datetime
import json
import os
import re
import signal
import subprocess as sp
import sys
import time
from pathlib import Path

from storage import write_text

HOME = Path.home()
CONFIG = Path(os.getenv("XDG_CONFIG_HOME") or HOME / ".config")
STATE = Path(os.getenv("XDG_STATE_HOME") or HOME / ".local/state") / "ambar" / "desk"
DOCS = HOME / "Documents" / "ambar"
AUTOSTART = CONFIG / "autostart"
PROC = Path("/proc")
TICKS = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
PROTECTED = {
    "systemd",
    "systemd-logind",
    "quickshell",
    "qs",
    "pipewire",
    "pipewire-pulse",
    "wireplumber",
    "dbus-daemon",
    "dbus-broker",
    "Hyprland",
    "hyprland",
    "start-hyprland",
    "hyprlock",
    "hypridle",
    "mako",
    "sddm",
    "Xwayland",
    "ssh-agent",
    "dbus-broker-lau",
    "gpg-agent",
}
previous = {}


def cmd(*args):
    return sp.run(
        args, capture_output=True, text=True, timeout=5, check=True
    ).stdout.strip()


def read(path):
    if path.is_symlink():
        raise ValueError("Open a regular file")
    if not path.exists():
        return ""
    if not path.is_file() or path.stat().st_size > 4 * 1024 * 1024:
        raise ValueError("File too large")
    return path.read_text()


def sample(pid):
    d = PROC / str(pid)
    raw = (d / "stat").read_text(errors="replace")
    rest = raw[raw.rfind(")") + 2 :].split()
    name = raw[raw.find("(") + 1 : raw.rfind(")")]
    token = f"{pid}-{rest[19]}"
    safe = (
        pid > 1
        and pid not in {os.getpid(), os.getppid()}
        and d.stat().st_uid == os.getuid()
        and name not in PROTECTED
        and rest[0] != "Z"
    )
    return token, name, int(rest[11]) + int(rest[12]), int(rest[21]) * PAGE, safe


def visible_pids():
    try:
        return {
            int(w.get("pid", 0))
            for w in json.loads(cmd("hyprctl", "-j", "clients"))
            if w.get("mapped")
        }
    except (OSError, sp.SubprocessError, ValueError):
        return None


def processes():
    global previous
    now = time.monotonic()
    visible = visible_pids()
    rows = []
    new = {}
    for d in PROC.iterdir():
        if not d.name.isdecimal():
            continue
        pid = int(d.name)
        try:
            token, name, ticks, mem, safe = sample(pid)
        except (OSError, IndexError, ValueError):
            continue
        stamp, last = previous.get(token, (now, ticks))
        cpu = 100 * (ticks - last) / max(1, (now - stamp) * TICKS)
        new[token] = (now, ticks)
        rows.append(
            {
                "id": token,
                "pid": pid,
                "name": name,
                "cpu": round(max(0, cpu), 1),
                "ram": round(mem / 1048576, 1),
                "can": safe,
                "bg": visible is not None and pid not in visible,
            }
        )
    previous = new
    return {
        "rows": sorted(rows, key=lambda r: (-r["cpu"], -r["ram"])),
        "unavailable": visible is None,
    }


def end_selected(ids, background=False):
    if not ids or len(ids) > 32:
        raise ValueError("Choose up to 32 processes")
    visible = visible_pids() if background else set()
    if visible is None:
        raise ValueError("Window list unavailable")
    count = 0
    for token in set(ids):
        if not re.fullmatch(r"\d+-\d+", token) or token not in previous:
            continue
        pid = int(token.split("-")[0])
        if pid in visible:
            continue
        try:
            fd = os.pidfd_open(pid)
            try:
                current, _, _, _, safe = sample(pid)
                if safe and token == current:
                    signal.pidfd_send_signal(fd, signal.SIGTERM)
                    count += 1
            finally:
                os.close(fd)
        except OSError:
            continue
    return {"message": f"Requested exit for {count} of {len(ids)}"}


def desktops():
    dirs = [AUTOSTART] + [
        Path(x) / "autostart"
        for x in (os.getenv("XDG_CONFIG_DIRS") or "/etc/xdg").split(":")
        if x.startswith("/")
    ]
    found = {}
    for directory in dirs:
        for p in sorted(directory.glob("*.desktop")):
            if p.name in found or not p.is_file():
                continue
            try:
                config = configparser.ConfigParser(interpolation=None, strict=False)
                config.read(p)
                entry = config["Desktop Entry"]
                enabled = not entry.getboolean("Hidden", fallback=False)
                found[p.name] = (
                    p,
                    {
                        "id": "xdg:" + p.name,
                        "name": entry.get("Name", p.stem),
                        "enabled": enabled,
                        "kind": "Login",
                        "can": not p.is_symlink() and bool(entry.get("Exec")),
                    },
                )
            except (OSError, ValueError, KeyError, configparser.Error):
                continue
    return found


def services(user):
    flags = ["--user"] if user else []
    try:
        lines = cmd(
            "systemctl",
            *flags,
            "list-unit-files",
            "--type=service",
            "--no-legend",
            "--no-pager",
            "--plain",
        ).splitlines()
    except (OSError, sp.SubprocessError):
        return []
    result = []
    for line in lines:
        words = line.split()
        if len(words) < 2 or words[1] not in (
            ("enabled", "disabled") if user else ("enabled",)
        ):
            continue
        name = words[0]
        if not re.fullmatch(r"[\w.][\w@.-]*\.service", name):
            continue
        allowed = (
            user
            and not name.startswith(
                (
                    "dbus",
                    "pipewire",
                    "wireplumber",
                    "systemd",
                    "hypr",
                    "xdg-",
                    "gpg",
                    "ssh",
                    "quickshell",
                )
            )
            and "@." not in name
        )
        result.append(
            {
                "id": ("user:" if user else "boot:") + name,
                "name": name,
                "enabled": words[1] == "enabled",
                "kind": "User" if user else "Boot",
                "can": allowed,
            }
        )
    return result


def startup():
    rows = [r for _, r in desktops().values()] + services(True) + services(False)
    return {"rows": sorted(rows, key=lambda r: (not r["enabled"], r["name"].lower()))}


def toggle(data):
    key = data["id"]
    want = data["enabled"]
    if not isinstance(key, str) or type(want) is not bool:
        raise ValueError("Invalid choice")
    if key.startswith("xdg:"):
        p, r = desktops()[key[4:]]
        dest = AUTOSTART / p.name
        if not r["can"] or dest.is_symlink() or (dest.exists() and p != dest):
            raise ValueError("Protected entry")
        lines = p.read_text().splitlines()
        i = lines.index("[Desktop Entry]") + 1
        j = next(
            (k for k in range(i, len(lines)) if lines[k].startswith("[")), len(lines)
        )
        lines[i:j] = [
            x for x in lines[i:j] if not re.match(r"^\s*Hidden\s*=", x, re.IGNORECASE)
        ] + ["Hidden=" + ("false" if want else "true")]
        write_text(dest, "\n".join(lines) + "\n")
    else:
        row = next((x for x in services(True) if x["id"] == key and x["can"]), None)
        if not row:
            raise ValueError("Protected service")
        cmd("systemctl", "--user", "enable" if want else "disable", "--", row["name"])
    return dict(message="Saved for future sessions", **startup())


def handle(op, data):
    if not isinstance(data, dict):
        raise ValueError("Invalid request")
    if op == "processes":
        return processes()
    if op == "end":
        return end_selected(data["ids"], data.get("background", False))
    if op == "startup":
        return startup()
    if op == "toggle":
        return toggle(data)
    if op == "day":
        day = datetime.date.fromisoformat(data["date"])
        path = STATE / "calendar" / (day.isoformat() + ".txt")
        if "note" in data:
            if not isinstance(data["note"], str):
                raise ValueError("The note must be text")
            if len(data["note"].encode()) > 1024 * 1024:
                raise ValueError("Maximum note size is 1 MiB")
            write_text(path, data["note"])
        return {
            "date": day.isoformat(),
            "token": data.get("token"),
            "saved": "note" in data,
            "note": read(path),
            "days": [
                q.stem
                for q in path.parent.glob(day.strftime("%Y-%m-*.txt"))
                if q.stat().st_size
            ],
        }
    if op == "paint":
        p = STATE / "drawing.json"
        if "paths" in data:
            text = json.dumps(data["paths"], separators=(",", ":"))
            if len(text) > 4_000_000:
                raise ValueError("Export a PNG before adding more strokes")
            write_text(p, text)
            return {"message": "Draft saved"}
        return {"paths": json.loads(read(p) or "[]")}
    if op == "export":
        DOCS.mkdir(mode=0o700, parents=True, exist_ok=True)
        return {
            "path": str(
                DOCS / datetime.datetime.now().strftime("Sketch-%Y%m%d-%H%M%S-%f.png")
            )
        }
    raise ValueError("Unknown request")


if __name__ == "__main__":
    os.umask(0o077)
    for line in sys.stdin:
        op, data = "", {}
        try:
            op, data = json.loads(line)
            answer = handle(op, data)
        except (
            OSError,
            ValueError,
            TypeError,
            KeyError,
            IndexError,
            sp.SubprocessError,
        ) as e:
            answer = {"error": str(e)[:180]}
            if op == "day" and isinstance(data, dict):
                answer.update(
                    date=data.get("date"), token=data.get("token"), saved="note" in data
                )
        print(json.dumps([op, answer]), flush=True)
