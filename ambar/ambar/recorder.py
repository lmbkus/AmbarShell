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
VOICE_PIPE = RUNTIME / "voice-stop"
VOICE_FOLDER = Path.home() / "Music" / "Voice Notes"
LOG = (
    Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state")
    / "ambar"
    / "recorder.log"
)


def channel(send=False, pipe=None):
    try:
        fd = os.open(pipe or PIPE, os.O_WRONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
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


def command(path, area, audio, options=None):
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
    if audio:
        sink = read("pactl", "get-default-sink")
        sources = read("pactl", "list", "short", "sources").splitlines()
        name = sink + ".monitor"
        if not sink or not any(row.split()[1:2] == [name] for row in sources):
            raise ValueError(
                "No output monitor available. Check PipeWire or choose silent video."
            )
        cmd.extend(["--audio-backend=pulse", "--audio=" + name])
    return cmd


def capture(cmd, refresh, pipe=None, logfile=None):
    pipe = pipe or PIPE
    logfile = logfile or LOG
    logfile.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    pipe.unlink(missing_ok=True)
    os.mkfifo(pipe, 0o600)
    with contextlib.ExitStack() as stack:
        stack.callback(pipe.unlink, missing_ok=True)
        log = stack.enter_context(logfile.open("wb"))
        video = sp.Popen(
            cmd, stdin=sp.DEVNULL, stdout=log, stderr=log, start_new_session=True
        )
        try:
            control = os.open(pipe, os.O_RDWR | os.O_NONBLOCK)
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


def save(area, audio, notify, refresh):
    FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
    options = preferences.load()
    name = datetime.now().strftime("Ambar-%Y-%m-%d-%H%M%S-%f.") + options["container"]
    path = FOLDER / name
    cmd = command(path, area, audio, options)
    time.sleep(0.35)
    try:
        code = capture(cmd, refresh)
    except sp.TimeoutExpired:
        return notify(f"Recorder timed out. Check {LOG}")
    finally:
        refresh()
    video = read(
        "ffprobe",
        "-v",
        "error",
        "-select_streams",
        "v:0",
        "-show_entries",
        "stream=codec_type",
        "-of",
        "csv=p=0",
        str(path),
    )
    if code == 0 and video == "video":
        notify("Saved to Videos/Recordings/" + name)
    else:
        notify(f"Recording could not be verified. Check {LOG}")


def menu(notify, refresh):
    from picker import pick

    if stop():
        return
    missing = [tool for tool in ("wf-recorder", "ffprobe") if not shutil.which(tool)]
    if missing:
        return notify("Missing recording tools · " + ", ".join(missing))
    RUNTIME.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (RUNTIME / "session.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return notify("Recorder is busy.")
        prefs = preferences.load()
        choice, _ = pick(
            "Record",
            [
                "Screen  ·  Silent",
                "Region  ·  Silent",
                "Screen  ·  System audio",
                "Region  ·  System audio",
            ],
            f"{prefs['fps']} fps   ·   {prefs['container'].upper()}   ·   Super + Alt + R to stop and save",
        )
        if choice is None:
            return
        area = None
        if choice in (1, 3):
            selection = sp.run(["slurp"], capture_output=True, text=True)
            if selection.returncode or not selection.stdout.strip():
                return
            area = selection.stdout.strip()
        save(area, choice >= 2, notify, refresh)


def voice_started():
    return channel(pipe=VOICE_PIPE)


def stop_voice():
    return bool(channel(True, VOICE_PIPE))


def finish_sessions(timeout=16):
    stop()
    stop_voice()
    deadline = time.monotonic() + timeout
    for name in ("voice.lock", "session.lock"):
        lock = RUNTIME / name
        if not lock.exists():
            continue
        with lock.open("r") as handle:
            while True:
                try:
                    fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except BlockingIOError:
                    if time.monotonic() >= deadline:
                        return False
                    time.sleep(0.1)
    return True


def voice_command(path, source):
    if (
        not source
        or source.startswith("-")
        or source.endswith(".monitor")
        or any(c.isspace() for c in source)
    ):
        raise ValueError("Select a microphone as the default input in Audio.")
    return [
        "ffmpeg",
        "-nostdin",
        "-n",
        "-loglevel",
        "error",
        "-f",
        "pulse",
        "-i",
        source,
        "-vn",
        "-ac",
        "1",
        "-ar",
        "48000",
        "-c:a",
        *(
            ["libopus", "-b:a", "64k", "-application", "voip"]
            if Path(path).suffix == ".opus"
            else ["flac"]
        ),
        str(path),
    ]


def voice(notify, refresh):
    if stop_voice():
        return
    missing = [t for t in ("ffmpeg", "ffprobe", "pactl") if not shutil.which(t)]
    if missing:
        return notify("Missing voice tools: " + ", ".join(missing))
    RUNTIME.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (RUNTIME / "voice.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return notify("Voice recorder is busy.")
        ext = preferences.load()["voiceFormat"]
        name = datetime.now().strftime("Voice-%Y%m%d-%H%M%S-%f.") + ext
        path = VOICE_FOLDER / name
        source = read("pactl", "get-default-source")
        cmd = voice_command(path, source)
        if "MUTED" in read("wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"):
            return notify("Microphone muted. Use Super + Alt + M, then record again.")
        VOICE_FOLDER.mkdir(parents=True, mode=0o700, exist_ok=True)
        logfile = LOG.with_name("voice.log")
        try:
            code = capture(cmd, refresh, VOICE_PIPE, logfile)
        except sp.TimeoutExpired:
            return notify("Voice recorder timed out. Check voice.log.")
        finally:
            refresh()
        duration = read(
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "a:0",
            "-show_entries",
            "stream=duration",
            "-of",
            "csv=p=0",
            str(path),
        )
        if (
            code in (0, 255)
            and re.fullmatch(r"[0-9]+(?:\.[0-9]+)?", duration)
            and float(duration) > 0
        ):
            notify("Saved to Music/Voice Notes/" + name)
        else:
            notify("Voice note could not be verified. Check voice.log.")
