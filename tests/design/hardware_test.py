import pathlib
import sys
import tempfile

sys.path.insert(0, sys.argv[1])
import status


def directory(root, name, **files):
    path = root / name
    path.mkdir()
    for key, value in files.items():
        (path / key).write_text(str(value))
    return path


with tempfile.TemporaryDirectory() as temp:
    root = pathlib.Path(temp)
    directory(root, "AC", type="Mains", online=1)
    directory(root, "mouse", type="Battery", scope="Device", capacity=19)
    assert status.battery_status(root) == (None, "AC · ?")
    first = directory(root, "BAT0", type="Battery", present=1, capacity=75,
                      energy_now=30, energy_full=40, status="Discharging")
    assert status.battery_status(root) == (75, "Discharging")
    second = directory(root, "BAT1", type="Battery", present=1, capacity=50,
                       energy_now=10, energy_full=20, status="Discharging")
    assert status.battery_status(root) == (67, "Discharging")
    (second / "energy_full").unlink()
    assert status.battery_status(root)[0] == 62
    (first / "present").write_text("0")
    assert status.battery_status(root)[0] == 50

with tempfile.TemporaryDirectory() as temp:
    root = pathlib.Path(temp)
    assert status.backlight(root) == (None, -1)
    directory(root, "acpi_video0", type="firmware", brightness=6, max_brightness=10)
    raw = directory(root, "intel_backlight", type="raw", brightness=50, max_brightness=200)
    assert status.backlight(root) == ("intel_backlight", 25)
    (raw / "max_brightness").write_text("0")
    assert status.backlight(root) == ("acpi_video0", 60)

print("Señales de batería y retroiluminación verificadas.")
