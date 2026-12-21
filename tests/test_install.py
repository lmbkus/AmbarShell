import importlib.util
import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

PROJECT = Path(__file__).resolve().parents[1]


class Install(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home = Path(temp.name)
        env = patch.dict(
            os.environ,
            {
                "HOME": str(home),
                "XDG_CONFIG_HOME": str(home / "config"),
                "XDG_STATE_HOME": str(home / "state"),
                "XDG_CACHE_HOME": str(home / "cache"),
                "XDG_DATA_HOME": str(home / "data"),
                "KITTY_CONFIG_DIRECTORY": str(home / "config/kitty"),
            },
        )
        env.start()
        self.addCleanup(env.stop)
        spec = importlib.util.spec_from_file_location(
            "installer", PROJECT / "install.py"
        )
        self.i = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.i)
        i = self.i
        self.targets = (i.theme, i.state, i.cache)
        self.name = "ambar-studio"
        for path in self.targets:
            for folder, value in (
                (path, "destination"),
                (path.with_name(self.name), "active"),
            ):
                folder.mkdir(parents=True)
                (folder / "sample").write_text(value)
        for name in (self.name, i.theme.name):
            folder = i.root / name
            marker = i.state.parent / name / "backup-1"
            marker.mkdir()
            (marker / "manifest.json").write_text("[]")
            (folder / "backup").write_text(str(marker))
            (folder / "restore.py").touch()
            (folder / "ui").mkdir()
            (folder / "ui/shell.qml").touch()
        i.lua.parent.mkdir()
        self.config = f'local run = "python3 $HOME/.config/{self.name}/control.py"'
        i.lua.write_text(self.config)
        self.output = io.StringIO()

    def install(self, check=False, answer="y"):
        i = self.i
        with (
            patch.object(i, "preflight"),
            patch.object(
                sys, "argv", ["install.py", "--check" if check else "--files-only"]
            ),
            patch.object(sys.stdin, "isatty", return_value=True),
            patch("builtins.input", return_value=answer),
            redirect_stdout(self.output),
        ):
            i.install()

    def assert_originals(self):
        self.assertEqual(self.i.lua.read_text(), self.config)
        for target in self.targets:
            self.assertEqual((target / "sample").read_text(), "destination")
            self.assertEqual(
                (target.with_name(self.name) / "sample").read_text(), "active"
            )
            self.assertFalse(list(target.parent.glob("ambar-preserved-*")))

    def test_old_audio_filter(self):
        i = self.i
        unit = "ambar-equalizer.service"
        old = i.state / "desk/eq.json"
        old.parent.mkdir(exist_ok=True)
        old.write_text('{"unit":"ambar-equalizer.service","master":"speakers"}')
        active = "ambar_eq_live"
        transient = "yes"
        calls = []

        def run(args, **kwargs):
            calls.append(args)
            reply = ""
            if args[0] == "systemctl" and args[2] == "show":
                reply = "active" if args[5] == "ActiveState" else transient
            if args[0] == "pactl":
                reply = (
                    active
                    if args[1] == "get-default-sink"
                    else "3 speakers\n4 ambar_eq_live"
                )
            return i.subprocess.CompletedProcess(args, 0, reply, "")

        with patch.object(i.subprocess, "run", side_effect=run):
            with redirect_stdout(self.output):
                i.retire_previous_filter()
                self.assertEqual(
                    calls[-2:],
                    [
                        ("pactl", "set-default-sink", "speakers"),
                        ("systemctl", "--user", "stop", unit),
                    ],
                )
                active = "headphones"
                calls.clear()
                i.retire_previous_filter()
                self.assertFalse(any(c[1] == "set-default-sink" for c in calls))
                self.assertEqual(calls[-1], ("systemctl", "--user", "stop", unit))
                transient = "no"
                calls.clear()
                i.retire_previous_filter()
                self.assertTrue(all(c[2] == "show" for c in calls))
                old.write_text('{"unit":"other.service"}')
                calls.clear()
                i.retire_previous_filter()
                self.assertFalse(calls)

    def test_filter_cleanup_only_after_install(self):
        with (
            patch.object(self.i, "retire_previous_filter") as cleanup,
            patch.object(self.i, "verify"),
        ):
            self.install(check=True)
            cleanup.assert_not_called()
            with self.assertRaises(SystemExit):
                self.install(answer="n")
            cleanup.assert_not_called()
            self.install()
            cleanup.assert_called_once()

    def test_check_and_decline(self):
        self.install(check=True)
        self.assertEqual(self.output.getvalue().count("Preserve "), 3)
        self.assert_originals()
        with self.assertRaisesRegex(SystemExit, "Cancelled"):
            self.install(answer="n")
        self.assert_originals()

    def test_two_sets_and_restore(self):
        i = self.i
        with patch.object(i, "verify"):
            self.install()
        for path in self.targets:
            (kept,) = path.parent.glob("ambar-preserved-*")
            self.assertEqual((kept / "sample").read_text(), "destination")
        self.assertEqual((i.state / "sample").read_text(), "active")
        self.assertTrue((i.theme / "active/wallpaper.png").is_file())
        with redirect_stdout(self.output):
            i.restore()
        self.assert_originals()

    def test_failed_validation(self):
        with (
            patch.object(self.i, "verify", side_effect=SystemExit("invalid")),
            self.assertRaisesRegex(SystemExit, "invalid"),
        ):
            self.install()
        self.assert_originals()

    def test_ambiguous_controller(self):
        self.i.lua.write_text(self.config + '\nlocal second = "/ambar/control.py"')
        with self.assertRaisesRegex(SystemExit, "Multiple Ambar controllers"):
            self.install(check=True)

    def test_linked_cache(self):
        cache = self.i.cache
        folder = cache.with_name("separate")
        cache.rename(folder)
        cache.symlink_to(folder)
        with self.assertRaisesRegex(SystemExit, "symlink"):
            self.install()
        self.assertTrue(cache.is_symlink())
        self.assert_originals()

    def test_missing_preserved_setup(self):
        i = self.i
        with patch.object(i, "verify"):
            self.install()
        (saved,) = i.root.glob("ambar-preserved-*")
        saved.rename(i.root / "offline")
        with self.assertRaisesRegex(SystemExit, "Missing preserved"):
            i.restore()
        self.assertTrue((i.theme / "active/wallpaper.png").is_file())
        self.assertEqual((i.state / "sample").read_text(), "active")

    def test_new_home_and_restore_launchers(self):
        i = self.i
        i.theme.rename(i.root / "saved-test-fixture")
        i.lua.unlink()
        apps = Path(os.environ["XDG_DATA_HOME"]) / "applications"
        custom = i.root / "kdeglobals"
        custom.write_bytes(b"[Icons]\nTheme=Personal\n")
        with patch.object(i, "verify"):
            self.install()
        self.assertEqual(
            Path((i.theme / "active/source").read_text()), i.theme / "bridge.webp"
        )
        entry = (apps / "org.kde.dolphin.desktop").read_text()
        self.assertIn("DBusActivatable=false", entry)
        self.assertIn('control.py" files %U', entry)
        self.assertIn("QT_QPA_PLATFORMTHEME", i.lua.read_text())
        for name in [
            "kde/kdeglobals",
            "share/color-schemes/Ambar.colors",
            "fastfetch.jsonc",
            "wallpaper.png",
        ]:
            self.assertTrue((i.theme / "active" / name).is_file())
        self.assertEqual(custom.read_bytes(), b"[Icons]\nTheme=Personal\n")
        with redirect_stdout(self.output):
            i.restore()
        self.assertFalse(i.lua.exists())
        self.assertFalse(i.theme.exists())
        self.assertFalse(list(apps.glob("*.desktop")))
        self.assertEqual(custom.read_bytes(), b"[Icons]\nTheme=Personal\n")

    def test_restore_removed_wallpaper_and_preserve_user_entry(self):
        i = self.i
        i.lua.write_text("local x = '/ambar/control.py'")
        old = i.theme / "active"
        old.mkdir()
        (old / "source").write_text(str(i.theme / "sunset.png"))
        (old / "wallpaper.png").write_bytes(b"original user data")
        entry = (
            Path(os.environ["XDG_DATA_HOME"]) / "applications/org.kde.dolphin.desktop"
        )
        entry.parent.mkdir(parents=True)
        entry.write_text("[Desktop Entry]\nName=Files\nExec=dolphin %U\n")
        previous = entry.read_bytes()
        with patch.object(i, "verify"):
            self.install()
        self.assertEqual((old / "source").read_text(), str(i.theme / "bridge.webp"))
        self.assertEqual(entry.read_bytes(), previous)
        with redirect_stdout(self.output):
            i.restore()
        self.assertEqual((old / "wallpaper.png").read_bytes(), b"original user data")
        self.assertEqual(entry.read_bytes(), previous)
