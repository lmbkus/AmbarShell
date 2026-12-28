import base64
import datetime
from io import BytesIO
import json
import os
from pathlib import Path
import select
import subprocess
import sys
from unittest.mock import patch

root = Path(sys.argv[1])
if root.parent != Path(os.environ["XDG_CONFIG_HOME"]) or Path.home() != root.parent.parent / "home":
    raise RuntimeError("Run through scripts/verificar.sh")
sys.path.insert(0, str(root))
import ambient
import desktools
import importvideo
import places
import plugins
import preferences
import theme

requests = [
    ["day", {"date": "2028-01-02", "note": None, "token": 1}],
    ["toggle", {"id": 0, "enabled": True}],
    ["paint", None],
    ["day", {"date": "2028-01-02", "note": "Evento\nOtra línea", "token": 7}],
]
replies = subprocess.check_output(
    [sys.executable, "-B", str(root / "desktools.py")], text=True, timeout=5,
    input="".join(json.dumps(q) + "\n" for q in requests)
)
answers = [json.loads(line)[1] for line in replies.splitlines()]
assert len(answers) == len(requests) and all("error" in result for result in answers[:-1])
assert answers[-1]["token"] == 7 and answers[-1]["saved"]
assert ambient.upcoming(datetime.date(2027, 12, 31)).endswith("Evento")
with patch("desktools.cmd", return_value="unit.service enabled\npipewire.service enabled\n"):
    assert [s["can"] for s in desktools.services(True)] == [True, False]
    assert not any(s["can"] for s in desktools.services(False))

city = places.lookup("-34.90, -56.16")[0]["value"]
assert places.coordinates(city) == (-34.9, -56.16)
assert places.coordinates("Test|100|0") is None
fixture = {"current":{"temperature_2m":23.2, "weather_code":2}}
with patch("ambient.urlopen", return_value=BytesIO(json.dumps(fixture).encode())) as fetch:
    assert ambient.forecast(city, True) == "23°  Cloudy"
    assert ambient.forecast(city, True) == "23°  Cloudy"
    fetch.assert_called_once()
with patch("ambient.urlopen", side_effect=OSError):
    assert ambient.forecast("Sample|0|0", True) == ""

manifest = Path.home() / "Aplicación de prueba.json"
manifest.write_text(json.dumps({"id":"browser", "name":"Navegador", "desktopId":"example.desktop"}))
shortcut = plugins.read_manifest(manifest.as_uri())
assert plugins.valid_settings({shortcut["id"]: {**shortcut["shortcut"], "enabled":True, "label":""}})
for content in ["{}", "{", " " * 8193]:
    manifest.write_text(content)
    try:
        plugins.read_manifest(manifest.as_uri())
    except ValueError:
        continue
    raise AssertionError("Invalid plugin accepted")

palette = json.loads((root / "preset/bridge.json").read_text())
with patch("preferences.subprocess.run"), patch("control.refresh_borders", return_value=True):
    theme.render(theme.ACTIVE, palette, preferences.load())
    for choice in preferences.OPTIONS["palette"]:
        preferences.apply({**preferences.load(), "palette": choice})
        assert preferences.load()["palette"] == choice
        expected = palette if choice == "auto" else preferences.PALETTES[choice]["colors"]
        assert json.loads((theme.ACTIVE / "palette.json").read_text()) == expected

    def files():
        return {p:p.read_bytes() for p in theme.ACTIVE.rglob("*") if p.is_file()}

    original = files()
    saved = preferences.load()
    with patch("preferences.save", side_effect=OSError("Simulated full disk")):
        try:
            preferences.apply({**saved, "palette":"auto"})
        except OSError:
            pass
        else:
            raise AssertionError("Write failure not propagated")
    assert files() == original and preferences.load() == saved
print("Paletas, recuperación al fallar el guardado, complementos, servicios y clima simulado comprobados.")

source = Path.home() / "Prueba de vídeo.mkv"
subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-f", "lavfi", "-i",
                "testsrc2=size=128x72:rate=24:duration=0.5", "-c:v", "ffv1", str(source)],
               check=True, timeout=10)
folder = Path.home() / "Live"
video = importvideo.convert(source, folder)
assert importvideo.convert(source, folder) != video
with subprocess.Popen([sys.executable, "-B", str(root / "liveframes.py"), video.as_uri()],
                      stdout=subprocess.PIPE) as process:
    try:
        frames = []
        for _ in range(3):
            assert select.select([process.stdout], [], [], 6)[0], "Video decoder timeout"
            frame = base64.b64decode(process.stdout.readline())
            assert frame.startswith(b"\xff\xd8") and frame.endswith(b"\xff\xd9")
            frames.append(frame)
        assert len(set(frames)) > 1
    finally:
        process.terminate()
        process.wait(timeout=5)
print("Conversión del fondo animado y reproducción por FFmpeg comprobadas.")
