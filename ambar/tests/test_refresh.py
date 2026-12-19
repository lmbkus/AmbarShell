import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import control
import theme


class Refresh(unittest.TestCase):
    def test_color_only(self):
        with (
            tempfile.TemporaryDirectory() as temp,
            patch.object(control, "ACTIVE", Path(temp)),
            patch.object(control, "output", return_value="ok") as call,
        ):
            path = Path(temp) / "palette.json"
            path.write_text(json.dumps(theme.DEFAULT))
            self.assertTrue(control.refresh_borders())
            self.assertEqual(call.call_args.args[:2], ("hyprctl", "eval"))
            self.assertIn("active_border", call.call_args.args[2])
            path.write_text('{"amber":"bad", "ember":"#123456", "line":"#abcdef"}')
            self.assertFalse(control.refresh_borders())
            call.assert_called_once()

    def test_preserve_workspace(self):
        with (
            tempfile.TemporaryDirectory() as temp,
            patch.object(control, "STATE", Path(temp)),
            patch.object(theme, "change"),
            patch.object(control, "run") as run,
            patch.object(control, "ipc") as ipc,
            patch.object(control, "refresh_borders", return_value=True),
        ):
            control.dispatch("reset")
            self.assertNotIn("hyprctl", [call.args[0] for call in run.call_args_list])
            ipc.assert_called_once_with("wallpaper")

    def test_no_rescan(self):
        with (
            patch.object(
                theme, "library", side_effect=AssertionError("unexpected scan")
            ),
            patch.object(theme, "apply") as apply,
        ):
            target = next(iter(theme.BUILTIN))
            theme.change("choose", str(target))
            apply.assert_called_once_with(target)
            with self.assertRaises(ValueError):
                theme.change("choose", "/tmp/outside.png")
