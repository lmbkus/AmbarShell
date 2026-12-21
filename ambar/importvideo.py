import os
import subprocess
import sys
import tempfile
from pathlib import Path


def convert(source, folder):
    source = Path(source).expanduser().resolve(strict=True)
    if not source.is_file() or source.suffix.lower() not in {".mp4", ".mkv", ".webm", ".mov", ".m4v"}:
        raise ValueError("Elegí un archivo de video local MP4, MKV, WebM, M4V o MOV.")
    folder.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=folder) as tmp:
        dest = Path(tmp) / "video.part"
        subprocess.run([
            "ffmpeg", "-hide_banner", "-nostdin", "-v", "error", "-stats",
            "-protocol_whitelist", "file,pipe", "-fflags", "+genpts+discardcorrupt",
            "-threads", "2", "-i", str(source), "-map", "0:V:0", "-an", "-sn", "-dn",
            "-map_metadata", "-1", "-map_chapters", "-1", "-filter_threads", "1",
            "-vf", "setpts=PTS-STARTPTS,fps=24,scale=w='min(1280,iw)':h='min(720,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2,format=yuv420p",
            "-c:v", "libx264", "-preset", "veryfast", "-threads", "2", "-crf", "21",
            "-movflags", "+faststart", "-abort_on", "empty_output", "-f", "mp4", str(dest)
        ], check=True)
        name = os.fsencode(source.stem)[:200].decode("utf-8", "ignore") or "Live"
        for number in range(1,10001):
            suffix = "" if number == 1 else f" ({number})"
            out = folder / f"{name} - Live{suffix}.mp4"
            try:
                os.link(dest, out)
                return out
            except FileExistsError:
                continue
        raise ValueError("Elegí otro nombre de archivo.")


if __name__ == "__main__":
    os.umask(0o077)
    try:
        result = convert(sys.argv[1], Path.home() / "Pictures/Wallpapers/Live")
        print("Copia lista en", result)
        print("Volvé a abrir Super + P y elegí Live.")
    except (IndexError, OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"No se pudo importar el video. {error}")
