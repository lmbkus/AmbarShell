import fcntl
import getpass
import json
import os
import shutil
import socket
import struct
import subprocess
import sys
from ipaddress import IPv4Interface
from pathlib import Path

import preferences
import recorder

ROOT = Path(__file__).resolve().parent
STATE = Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state") / "ambar"


def read_file(path):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return ""


def battery_status(root=Path("/sys/class/power_supply")):
    batteries = []
    plugged = False
    for supply in sorted(root.glob("*")):
        kind = read_file(supply / "type")
        if kind == "Mains":
            plugged |= read_file(supply / "online") == "1"
            continue
        if kind != "Battery" or read_file(supply / "scope") == "Device":
            continue
        if read_file(supply / "present") == "0":
            continue
        percent = read_file(supply / "capacity")
        capacity = int(percent) if percent.isdecimal() and int(percent) <= 100 else None
        measurements = {}
        for field in ("energy", "charge"):
            now = read_file(supply / (field + "_now"))
            full = read_file(supply / (field + "_full"))
            if (
                now.isdecimal()
                and full.isdecimal()
                and int(full) > 0
                and int(now) <= int(full)
            ):
                measurements[field] = (int(now), int(full))
                if capacity is None:
                    capacity = round(100 * int(now) / int(full))
        if capacity is not None:
            batteries.append((capacity, read_file(supply / "status"), measurements))
    if not batteries:
        return None, "AC · ?" if plugged else "BAT ?"
    if len(batteries) == 1:
        capacity, status, _ = batteries[0]
        return capacity, status
    status = next((
        status for status in ("Charging", "Discharging", "Not charging", "Full")
        if any(item[1] == status for item in batteries)
    ), "")
    for field in ("energy", "charge"):
        if all(field in data for _, _, data in batteries):
            present, maximum = map(sum, zip(*(data[field] for _, _, data in batteries)))
            return round(100 * present / maximum), status
    return round(sum(item[0] for item in batteries) / len(batteries)), status


SIOCGIFADDR = 0x8915
SIOCGIFNETMASK = 0x891B
net_root = Path("/sys/class/net")


def route_metrics():
    metrics = {}
    for row in read_file("/proc/net/route").splitlines()[1:]:
        fields = row.split()
        if len(fields) < 8 or fields[1] != "00000000" or fields[7] != "00000000":
            continue
        try:
            name = fields[0]
            flags = int(fields[3], 16)
            metric = int(fields[6])
        except ValueError:
            continue
        if flags & 1 and not flags & 0x200:
            metrics[name] = min(metric, metrics.get(name, metric))
    return metrics


def local_address():
    metrics = route_metrics()
    devices = sorted(
        net_root.glob("*"),
        key=lambda dev: (metrics.get(dev.name, float("inf")), dev.name),
    )
    for dev in devices:
        if dev.name == "lo" or read_file(dev / "carrier") != "1":
            continue
        wifi = (dev / "wireless").exists() or dev.name.startswith("wl")
        if not (
            wifi or (dev / "device").exists() or dev.name.startswith(("en", "eth"))
        ):
            continue
        try:
            request = struct.pack("256s", os.fsencode(dev.name))
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
                addr = fcntl.ioctl(sock.fileno(), SIOCGIFADDR, request)
                mask = fcntl.ioctl(sock.fileno(), SIOCGIFNETMASK, request)
            address = IPv4Interface(
                (socket.inet_ntoa(addr[20:24]), socket.inet_ntoa(mask[20:24]))
            )
            if (
                address.ip.is_loopback
                or address.ip.is_unspecified
                or address.ip.is_link_local
            ):
                continue
            return ("wifi" if wifi else "lan"), str(address)
        except (OSError, ValueError):
            continue
    return "offline", "No IPv4"


def read_status():
    link, cidr = local_address()
    mem = {}
    for row in read_file("/proc/meminfo").splitlines():
        if row.startswith(("MemTotal:", "MemAvailable:")):
            key, n, *_ = row.split()
            mem[key] = int(n)
    used = (
        (mem["MemTotal:"] - mem["MemAvailable:"]) / 1048576 if len(mem) == 2 else None
    )
    ram = f"{used:.1f} GiB" if used is not None else "RAM"
    total = f"{mem['MemTotal:'] / 1048576:.1f} GiB" if "MemTotal:" in mem else "—"
    return link, cidr, ram, total, *battery_status()


def output(*args):
    try:
        return subprocess.check_output(
            args, text=True, stderr=subprocess.DEVNULL, timeout=1.2
        ).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def audio():
    vol = output("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")
    try:
        volume = round(float(vol.split()[1]) * 100)
    except (ValueError, IndexError):
        volume = -1
    return dict(volume=volume, muted="MUTED" in vol)


def backlight(root=Path("/sys/class/backlight")):
    priority = {"raw": 0, "platform": 1, "firmware": 2}
    for dev in sorted(root.glob("*"), key=lambda p: (priority.get(read_file(p / "type"), 3), p.name)):
        try:
            value = int(read_file(dev / "brightness"))
            maximum = int(read_file(dev / "max_brightness"))
        except ValueError:
            continue
        if maximum > 0 and 0 <= value <= maximum:
            return dev.name, round(100 * value / maximum)
    return None, -1


def brightness():
    if not shutil.which("brightnessctl"):
        return -1
    return backlight()[1]


def appearance():
    import theme

    root = theme.ACTIVE.resolve()
    src = Path((root / "source").read_text())
    return dict(
        theme=json.loads((root / "palette.json").read_text()),
        wallColors=json.loads(
            read_file(root / "wall-colors.json") or (root / "palette.json").read_text()
        ),
        wall=(root / "wallpaper.png").as_uri(),
        path=str(src),
        live=src.as_uri() if src.is_absolute() and src.suffix.lower() in theme.VIDEOS and src.is_file() else "",
        name=theme.title(src),
        host=socket.gethostname(),
        kernel=os.uname().release,
        user=getpass.getuser(),
    )


_cpu = None


def cpu_temp(hwmon=Path("/sys/class/hwmon")):
    readings = []
    for chip in hwmon.glob("hwmon*"):
        if read_file(chip / "name") not in ("coretemp", "k10temp", "zenpower", "cpu_thermal"):
            continue
        for sensor in chip.glob("temp*_input"):
            value = read_file(sensor)
            if value.isdecimal() and 0 < int(value) <= 130000:
                readings.append(int(value))
    return round(max(readings) / 1000) if readings else None


def resources():
    global _cpu
    result = {"temperature": cpu_temp()}
    try:
        first = read_file("/proc/stat").splitlines()[0]
        ticks = [int(v) for v in first.split()[1:9]]
        current = (sum(ticks), ticks[3] + ticks[4])
        if _cpu and current[0] > _cpu[0]:
            busy = 1 - (current[1] - _cpu[1]) / (current[0] - _cpu[0])
            result["cpu"] = max(0, min(100, round(busy * 100)))
        _cpu = current
    except (IndexError, ValueError):
        pass
    try:
        disk = shutil.disk_usage(Path.home())
        result.update(
            diskFree=round(disk.free / 2**30, 1),
            diskPercent=round(100 * disk.used / disk.total),
        )
    except (OSError, ZeroDivisionError):
        pass
    return result


def sample():
    link, ip, ram, total, pct, st = read_status()
    private = (STATE / "private").exists()
    return dict(
        ip="Private" if private else ip,
        private=private,
        recording=recorder.started(),
        link=link,
        ram=ram,
        total=total,
        pct=pct if pct is not None else -1,
        status=st,
        light=brightness(),
        uptime=int(float(read_file("/proc/uptime").split()[0])) // 60,
    )


def notices():
    import html
    import re

    def value(v):
        while isinstance(v, dict) and "data" in v:
            v = v["data"]
        return v

    def clean(v):
        plain = re.sub(r"<[^>]{1,128}>", "", str(value(v) or "")[:1200])
        return " ".join(html.unescape(plain).split())[:480]

    entries = []
    failed = False
    for mode in ("list", "history"):
        raw = output("makoctl", mode, "-j")
        try:
            items = value(json.loads(raw))
            if isinstance(items, dict):
                if "notifications" not in items:
                    raise ValueError
                items = items["notifications"]
            if not isinstance(items, list):
                raise ValueError
            if items and isinstance(items[0], list):
                items = items[0]
        except (ValueError, TypeError):
            failed = True
            continue
        for row in items[:32]:
            if not isinstance(row, dict):
                continue
            uid = value(row.get("id"))
            if not str(uid).isdecimal() or len(str(uid)) > 10:
                continue
            actions = value(row.get("actions", {}))
            entries.append(
                dict(
                    id=int(uid),
                    app=clean(row.get("app_name", row.get("app-name"))) or "Desktop",
                    title=clean(row.get("summary")) or "Notification",
                    body=clean(row.get("body")),
                    live=mode == "list",
                    urgent=str(value(row.get("urgency", ""))).lower()
                    in ("2", "critical"),
                    actionable=isinstance(actions, (list, dict))
                    and "default" in actions,
                )
            )
    return dict(notices=entries, noticeError=failed)


def collect(request):
    kind, _, mode = request.partition(" ")
    flags = mode.split()
    if kind == "inbox":
        return notices()
    if kind == "forget":
        return {"notices": None, "noticeError": False}
    if kind == "volume":
        return audio() if "native" not in flags else {}
    if kind == "light":
        return {"light": brightness()}
    result = sample()
    if kind == "init":
        result.update(
            preferences=preferences.load(),
            defaults=preferences.DEFAULTS,
            palettes=preferences.PALETTES,
        )
    if (
        "tiles" in flags
        or kind == "all"
        or (
            kind == "init"
            and result["preferences"]["widgetLayout"].keys() & {"disk", "system", "temp", "cpu"}
        )
    ):
        result.update(resources())
    if kind in ("init", "reset", "all"):
        result.update(appearance())
    if "native" not in flags and kind in ("init", "overview", "all"):
        result.update(audio())
    if kind in ("init", "system", "all"):
        result["quiet"] = "do-not-disturb" in output("makoctl", "mode").splitlines()
    return result


def stream(lines):
    previous = {}
    for line in lines:
        request = line.strip()
        kind = request.partition(" ")[0]
        if not kind:
            continue
        try:
            fields = collect(request)
        except (OSError, ValueError, IndexError) as error:
            print(f"Status unavailable: {error}", file=sys.stderr)
            continue
        diff = {k: v for k, v in fields.items() if previous.get(k) != v}
        if diff or kind in ("light", "volume"):
            print(json.dumps([kind, diff]), flush=True)
            previous.update(diff)


if __name__ == "__main__":
    if sys.argv[1:] == ["--stream"]:
        stream(sys.stdin)
    else:
        print(json.dumps(collect("all")))
