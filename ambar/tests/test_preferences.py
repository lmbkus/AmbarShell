import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import preferences
import theme


class Preferences(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.path = Path(t.name) / "desktop" / "settings.json"
        change = patch.object(preferences, "FILE", self.path)
        change.start()
        self.addCleanup(change.stop)

    def test_persistence(self):
        defaults = preferences.load()
        self.assertEqual(defaults["first"], 0)
        self.assertFalse(defaults["seconds"])
        for key, values in preferences.OPTIONS.items():
            for value in values:
                choice = {**defaults, key: value}
                preferences.save(choice)
                self.assertEqual(preferences.load(), choice)
        self.assertEqual(self.path.stat().st_mode & 0o777, 0o600)

    def test_recovery(self):
        self.path.parent.mkdir()
        self.path.write_text("{")
        self.assertEqual(preferences.load(), preferences.DEFAULTS)
        self.path.write_text(
            json.dumps({"first": True, "seconds": 1, "username": False, "foreign": 12})
        )
        self.assertEqual(preferences.load(), dict(preferences.DEFAULTS, username=False))

    def test_invalid_writes(self):
        preferences.save(preferences.DEFAULTS)
        prev = self.path.read_bytes()
        for data in (
            {},
            [],
            dict(preferences.DEFAULTS, poll=0),
            dict(preferences.DEFAULTS, seconds=1),
            dict(preferences.DEFAULTS, accent="unknown"),
        ):
            with self.assertRaises(ValueError):
                preferences.save(data)
        self.assertEqual(self.path.read_bytes(), prev)

    def isolated_theme(self, root):
        builtins = {}
        for path, name in theme.BUILTIN.items():
            image = root / path.name
            image.symlink_to(path)
            builtins[image] = name
        return patch.multiple(
            theme,
            ROOT=root,
            ACTIVE=root / "active",
            BUILTIN=builtins,
            FOLDER=root / "images",
        )

    def test_template_options_survive_wallpaper_change(self):
        root = self.path.parent
        root.mkdir(parents=True)
        with (
            self.isolated_theme(root),
            patch("preferences.subprocess.run") as reload,
        ):
            theme.change("reset")
            preferences.apply(
                dict(
                    preferences.DEFAULTS,
                    windows="off",
                    spaces="vertical",
                    stack=1,
                    preview=False,
                )
            )
            self.assertEqual(reload.call_count, 2)
            theme.change("next")
            self.assertIn(
                'spaces="vertical"', (root / "active/desktop.lua").read_text()
            )
            popup = (root / "active/mako").read_text()
            self.assertIn("max-visible=1", popup)
            self.assertIn("border-size=0", popup)
            self.assertNotIn("%b", popup)
            self.assertIn("anchor=top-right", popup)

    def test_rollback_if_save_fails(self):
        root = self.path.parent
        root.mkdir(parents=True)
        with (
            self.isolated_theme(root),
            patch("preferences.save", side_effect=OSError("failed")),
        ):
            theme.change("reset")
            paths = [root / "active/desktop.lua", root / "active/mako"]
            before = [p.read_bytes() for p in paths]
            with self.assertRaises(OSError):
                preferences.apply(dict(preferences.DEFAULTS, blur=False, timeout=8000))
            self.assertEqual([p.read_bytes() for p in paths], before)

    def test_catalog(self):
        def luminance(code):
            rgb = [v / 255 for v in bytes.fromhex(code[1:])]
            r, g, b = [
                v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in rgb
            ]
            return 0.2126 * r + 0.7152 * g + 0.0722 * b

        families = {}
        accents = set()
        for name, entry in preferences.PALETTES.items():
            colors = entry["colors"]
            group = entry["group"]
            families[group] = families.get(group, 0) + 1
            self.assertEqual(set(colors), set(theme.DEFAULT))
            for rgb in colors.values():
                self.assertRegex(rgb, "^#[a-f0-9]{6}$")
            for fg in ("fg", "soft", "amber"):
                contrast = (luminance(colors[fg]) + 0.05) / (
                    luminance(colors["panel"]) + 0.05
                )
                self.assertGreaterEqual(contrast, 4.5, name + " " + fg)
            accents.add(colors["amber"])
        self.assertEqual(len(accents), 64)
        self.assertEqual(list(families.values()), [8] * 8)

    def test_palette_change_and_follow(self):
        root = self.path.parent
        root.mkdir(parents=True)
        with (
            self.isolated_theme(root),
            patch("preferences.subprocess.run"),
            patch("control.refresh_borders", return_value=True),
        ):
            theme.change("reset")
            active = root / "active"
            old = (active / "wallpaper.png").lstat()
            for name, entry in preferences.PALETTES.items():
                preferences.apply(dict(preferences.DEFAULTS, palette=name))
                self.assertEqual(
                    json.loads((active / "palette.json").read_text()), entry["colors"]
                )
                self.assertIn(
                    entry["colors"]["bg"], (active / "kitty.conf").read_text()
                )
                self.assertIn(
                    entry["colors"]["amber"][1:], (active / "colors.lua").read_text()
                )
                self.assertEqual((active / "wallpaper.png").lstat().st_ino, old.st_ino)
            theme.change("next")
            self.assertEqual(
                json.loads((active / "palette.json").read_text()), entry["colors"]
            )
            preferences.apply(preferences.DEFAULTS)
            self.assertEqual(
                json.loads((active / "palette.json").read_text()),
                json.loads((theme.PRESET / "dahlias.json").read_text()),
            )

    def test_failed_palette_write(self):
        root = self.path.parent
        root.mkdir(parents=True)
        with self.isolated_theme(root), patch("preferences.save", side_effect=OSError):
            theme.change("reset")
            before = {
                f: f.read_bytes() for f in (root / "active").rglob("*") if f.is_file()
            }
            with self.assertRaises(OSError):
                preferences.apply(dict(preferences.DEFAULTS, palette="Iris"))
            for f, data in before.items():
                self.assertEqual(f.read_bytes(), data)
