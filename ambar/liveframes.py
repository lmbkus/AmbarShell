import base64
import os
import signal
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit


def frames(source):
    while line := source.readline(512):
        if not line.lower().startswith(b"content-length:"):
            continue
        size = int(line.partition(b":")[2])
        if not 0 < size <= 4 * 1024 * 1024 or source.readline(512).strip():
            raise ValueError("Invalid MJPEG header")
        frame = source.read(size)
        if len(frame) != size:
            return
        yield frame


def play(uri):
    url = urlsplit(uri)
    video = Path(unquote(url.path))
    if (
        url.scheme != "file"
        or url.netloc
        or not video.is_absolute()
        or not video.is_file()
        or video.suffix.lower() not in {".mp4", ".webm", ".mkv"}
    ):
        raise ValueError("Choose a local video")
    command = [
        "ffmpeg",
        "-nostdin",
        "-loglevel",
        "error",
        "-protocol_whitelist",
        "file,pipe",
        "-fflags", "+genpts+discardcorrupt",
        "-re",
        "-stream_loop",
        "-1",
        "-threads",
        "2",
        "-an", "-sn", "-dn",
        "-i",
        str(video),
        "-map",
        "0:V:0",
        "-an",
        "-sn",
        "-dn",
        "-filter_threads",
        "1",
        "-vf",
        "setpts=PTS-STARTPTS,fps=12,scale=w='min(960,iw)':h='min(720,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2,format=yuvj420p",
        "-threads",
        "1",
        "-c:v",
        "mjpeg",
        "-q:v",
        "5",
        "-f",
        "mpjpeg",
        "pipe:1",
    ]
    with subprocess.Popen(command, stdout=subprocess.PIPE) as media:
        try:
            for frame in frames(media.stdout):
                sys.stdout.buffer.write(base64.b64encode(frame) + b"\n")
                sys.stdout.buffer.flush()
            if media.wait(timeout=2):
                raise ValueError("FFmpeg could not decode this video")
        finally:
            if media.poll() is None:
                media.terminate()
                try:
                    media.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    media.kill()


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    os.nice(8)
    try:
        play(sys.argv[1])
    except BrokenPipeError:
        os._exit(0)
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        sys.exit(str(error))
