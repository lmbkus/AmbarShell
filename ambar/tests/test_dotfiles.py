import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import control
import status
import theme
from PIL import Image


class Power(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.dir = Path(t.name)

    def supply(self, name, **kw):
        dst = self.dir / name
        dst.mkdir()
        for k, v in kw.items():
            (dst / k).write_text(v)

    def test_missing(self):
        self.assertEqual(status.battery_status(self.dir), (None, "BAT ?"))

    def test_online(self):
        self.supply("AC", type="Mains", online="1")
        self.supply("BAT0", type="Battery", capacity="75", present="0")
        self.assertEqual(status.battery_status(self.dir), (None, "AC · ?"))

    def test_devices(self):
        self.supply("AAA", type="Battery", scope="Device", capacity="100")
        self.supply("Power", type="Battery", capacity="46", status="Charging")
        self.assertEqual(status.battery_status(self.dir), (46, "Charging"))

    def test_energy(self):
        self.supply(
            "BAT1",
            type="Battery",
            energy_now="23250",
            energy_full="31000",
            status="Discharging",
        )
        self.assertEqual(status.battery_status(self.dir), (75, "Discharging"))

    def test_charge(self):
        self.supply(
            "BAT1",
            type="Battery",
            charge_now="2000",
            charge_full="10000",
            status="Full",
        )
        self.assertEqual(status.battery_status(self.dir)[0], 20)


class Theme(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        root = Path(t.name)
        self.active = root / "active"
        self.folder = root / "pics"
        self.folder.mkdir()
        patcher = patch.multiple(
            theme,
            ROOT=root,
            ACTIVE=self.active,
            FOLDER=self.folder,
            CACHE=root / "cache",
        )
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_monochrome(self):
        p = theme.palette(Image.new("RGB", (200, 120), "gray"))
        self.assertEqual(set(p), set(theme.DEFAULT))
        self.assertTrue(all(len(c) == 7 and c[0] == "#" for c in p.values()))

    def test_change(self):
        a, b = [self.folder / name for name in ("red + test.png", 'blue "quote".webp')]
        for path, color in [(a, "red"), (b, "blue")]:
            Image.new("RGB", (210, 76), color).save(path)
        theme.change("choose", str(a))
        palette = (self.active / "palette.json").read_text()
        self.assertEqual(theme.source(), a)
        theme.change("choose", str(b))
        self.assertNotEqual((self.active / "palette.json").read_text(), palette)
        self.assertEqual(theme.source(), b)
        self.assertTrue((self.active / "wallpaper.png").is_file())
        self.assertTrue(theme.card(b)["image"].startswith("file:"))
        self.assertIn(
            json.loads((self.active / "palette.json").read_text())["amber"],
            (self.active / "kitty.conf").read_text(),
        )

    def test_error(self):
        p = self.folder / "invalid.jpg"
        p.write_bytes(b"not a jpeg")
        self.assertIsNone(theme.card(p))
        with self.assertRaises(OSError):
            theme.apply(p)
        self.assertFalse(self.active.exists())


class Actions(unittest.TestCase):
    def test_power_cancel(self):
        with (
            patch.object(control, "choose", return_value=0),
            patch.object(control, "run") as run,
        ):
            control.power("power")
            control.power("logout")
            run.assert_not_called()

    def test_volume_range(self):
        with (
            tempfile.TemporaryDirectory() as temp,
            patch.object(control, "STATE", Path(temp)),
            patch.object(control, "run") as run,
            patch.object(control, "refresh"),
        ):
            control.dispatch("volume", "109")
            self.assertEqual(run.call_args.args[-1], "100%")
            control.dispatch("light", "0")
            self.assertEqual(run.call_args.args[-1], "3%")

    def test_privacy(self):
        with (
            tempfile.TemporaryDirectory() as temp,
            patch.object(control, "STATE", Path(temp)),
            patch.object(control, "refresh"),
        ):
            control.dispatch("privacy")
            self.assertTrue((Path(temp) / "private").exists())
            control.dispatch("privacy")
            self.assertFalse((Path(temp) / "private").exists())


if __name__ == "__main__":
    unittest.main()
