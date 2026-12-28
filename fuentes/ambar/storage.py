import os
from pathlib import Path
from tempfile import NamedTemporaryFile


def write_file(path, content, *, mode=0o600, sync=False):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=path.parent, delete=False) as stream:
        staged = Path(stream.name)
        try:
            stream.write(content)
            stream.flush()
            os.fchmod(stream.fileno(), mode)
            if sync:
                os.fsync(stream.fileno())
            staged.replace(path)
        finally:
            staged.unlink(missing_ok=True)


def write_text(path, text, *, sync=False):
    write_file(path, text.encode("utf-8"), sync=sync)
