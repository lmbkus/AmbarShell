import contextlib
import fcntl
import json
import os
import re
import select
import shutil
import signal
import stat
import subprocess as sp
import time
from datetime import datetime
from pathlib import Path

import preferences

FOLDER = Path.home() / "Videos" / "Recordings"
RUNTIME = Path(os.getenv("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "ambar"
PIPE = RUNTIME / "stop"
LOG = (
    Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state")
    / "ambar"
    / "recorder.log"
)


def channel(send=False):
    try:
        fd = os.open(PIPE, os.O_WRONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
    except OSError:
        return 0
    try:
        info = os.fstat(fd)
        if not stat.S_ISFIFO(info.st_mode) or info.st_uid != os.getuid():
            return 0
        if send:
            os.write(fd, b"x")
        return int(info.st_ctime * 1000)
    except OSError:
        return 0
    finally:
        os.close(fd)


def started():
    return channel()


def stop():
    return bool(channel(True))


def read(*cmd):
    try:
        return sp.check_output(cmd, stderr=sp.DEVNULL, timeout=5, text=True).strip()
    except (OSError, sp.SubprocessError):
        return ""


def monitor():
    outputs = json.loads(read("hyprctl", "-j", "monitors") or "[]")
    for out in outputs:
        if out.get("focused") and out.get("name"):
            return out["name"]
    if len(outputs) == 1 and outputs[0].get("name"):
        return outputs[0]["name"]
    raise ValueError("Focus a display and try again.")


def region(value):
    match = re.fullmatch(r"(-?\d+),(-?\d+) (\d+)x(\d+)", value)
    if not match:
        raise ValueError("Invalid selection.")
    x, y, w, h = map(int, match.groups())
    if min(w, h) < 2:
        raise ValueError("Select a larger area.")
    return f"{x},{y} {w - w % 2}x{h - h % 2}"


def command(path, area, options=None):
    options = options or preferences.load()
    cmd = [
        "wf-recorder",
        "-f",
        str(path),
        "-c",
        "libx264",
        "-x",
        "yuv420p",
        "-p",
        "preset=" + options["encoder"],
        "-p",
        "crf=" + str(options["quality"]),
        "-r",
        str(options["fps"]),
    ]
    if area:
        cmd.extend(["-g", region(area)])
    else:
        cmd.extend(["-o", monitor()])
    sink = read("pactl", "get-default-sink")
    sources = read("pactl", "list", "short", "sources").splitlines()
    name = sink + ".monitor"
    if not sink or not any(row.split()[1:2] == [name] for row in sources):
        raise ValueError("No output monitor available. Check PipeWire and the audio output.")
    cmd.extend(["--audio-backend=pulse", "--audio=" + name])
    return cmd


def capture(cmd, refresh):
    LOG.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    PIPE.unlink(missing_ok=True)
    os.mkfifo(PIPE, 0o600)
    with contextlib.ExitStack() as stack:
        stack.callback(PIPE.unlink, missing_ok=True)
        log = stack.enter_context(LOG.open("wb"))
        video = sp.Popen(
            cmd, stdin=sp.DEVNULL, stdout=log, stderr=log, start_new_session=True
        )
        try:
            control = os.open(PIPE, os.O_RDWR | os.O_NONBLOCK)
            stack.callback(os.close, control)
            child = os.pidfd_open(video.pid)
            stack.callback(os.close, child)
            refresh()
            ready, _, _ = select.select([control, child], [], [])
            if control in ready and video.poll() is None:
                video.send_signal(signal.SIGINT)
            return video.wait(timeout=15)
        finally:
            if video.poll() is None:
                video.terminate()
                try:
                    video.wait(timeout=3)
                except sp.TimeoutExpired:
                    video.kill()
                    video.wait()


def save(area, notify, refresh):
    FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
    options = preferences.load()
    name = datetime.now().strftime("Ambar-%Y-%m-%d-%H%M%S-%f.") + options["container"]
    path = FOLDER / name
    cmd = command(path, area, options)
    time.sleep(0.35)
    try:
        code = capture(cmd, refresh)
    except sp.TimeoutExpired:
        return notify(f"Recorder timed out. Check {LOG}")
    finally:
        refresh()
    streams = read(
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "stream=codec_type",
        "-of",
        "csv=p=0",
        str(path),
    ).splitlines()
    if code == 0 and "video" in streams and "audio" in streams:
        notify("Saved to Videos/Recordings/" + name)
    elif "video" in streams and "audio" not in streams:
        notify("System audio is missing. Check PipeWire. Video kept in Videos/Recordings/" + name)
    else:
        notify(f"Recording could not be verified. Check {LOG}")


def menu(notify, refresh, mode=None):
    modes = ("screen-audio", "region-audio")
    if mode is not None and mode not in modes:
        raise ValueError("Unknown recording mode")

    if mode is None and stop():
        return
    tools = ["wf-recorder", "ffprobe", "pactl", "slurp" if mode == "region-audio" else "hyprctl"]
    missing = [tool for tool in tools if not shutil.which(tool)]
    if missing:
        return notify("Missing recording tools · " + ", ".join(missing))
    RUNTIME.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (RUNTIME / "session.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return notify("Recorder is busy.")
        area = None
        if mode == "region-audio":
            selection = sp.run(["slurp"], capture_output=True, text=True)
            if selection.returncode or not selection.stdout.strip():
                return
            area = selection.stdout.strip()
        save(area, notify, refresh)


def finish_sessions(timeout=16):
    stop()
    lock = RUNTIME / "session.lock"
    if not lock.exists():
        return True
    deadline = time.monotonic() + timeout
    with lock.open("r") as handle:
        while True:
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                return True
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    return False
                time.sleep(0.1)
