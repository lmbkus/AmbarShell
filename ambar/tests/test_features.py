import json
import os
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest.mock import call, patch

import control
import preferences
import recorder
import theme


class Features(unittest.TestCase):
    def test_color_overrides_stay_local(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            opts = dict(
                preferences.DEFAULTS,
                focused="#ff92bb",
                gradient="#6bcfff",
                unfocused="#686779",
                popup="#ff806c",
                clockTint="#8baaff",
            )
            theme.render(
                root, theme.DEFAULT, prefs := preferences.validate(opts, strict=True)
            )
            edge = json.loads((root / "borders.json").read_text())
            for key, alias in (
                ("focused", "amber"),
                ("gradient", "ember"),
                ("unfocused", "line"),
            ):
                self.assertEqual(edge[alias], prefs[key])
                self.assertIn(prefs[key][1:], (root / "colors.lua").read_text())
            self.assertIn(opts["popup"], (root / "mako").read_text())
            self.assertEqual(
                json.loads((root / "palette.json").read_text()), theme.DEFAULT
            )
            summary = json.loads((root / "fastfetch.jsonc").read_text())
            self.assertEqual(summary["logo"]["color"]["2"], theme.DEFAULT["amber"])
            self.assertNotIn("gpu", summary["modules"])

    def test_dolphin_preserves_file_arguments(self):
        args = ("file:///tmp/one%20two", "/tmp/Three Four")
        with patch("control.sp.Popen") as launch:
            control.dolphin(*args)
        self.assertEqual(launch.call_args.args[0], ["dolphin", "--new-window", *args])
        env = launch.call_args.kwargs["env"]
        self.assertEqual(env["QT_QPA_PLATFORMTHEME"], "kde")
        self.assertTrue(env["KDE_COLOR_SCHEME_PATH"].endswith("/Ambar.colors"))
        self.assertTrue(env["XDG_CONFIG_DIRS"].split(":")[0].endswith("/kde"))

    def test_clear_active_and_recent(self):
        data = dict(noticeError=False, notices=[{"live": True}, {"live": False}])
        with (
            patch("status.notices", return_value=data),
            patch("control.run") as run,
            patch("control.refresh"),
        ):
            run.return_value.returncode = 0
            control.clear_notices()
        self.assertEqual(
            run.call_args_list,
            [
                call("makoctl", "mode", "-a", "ambar-clearing"),
                call("makoctl", "dismiss", "-a", "-h"),
                call("makoctl", "restore"),
                call("makoctl", "dismiss", "-h"),
                call("makoctl", "mode", "-r", "ambar-clearing"),
            ],
        )

    def test_unmute_after_failure(self):
        with (
            patch("status.notices", return_value=dict(noticeError=False, notices=[])),
            patch("control.run") as run,
            patch("control.refresh"),
        ):
            run.return_value.returncode = 0

            def command(*args):
                if args[1] == "dismiss":
                    raise ValueError("dismiss failed")
                return run.return_value

            run.side_effect = command
            with self.assertRaises(ValueError):
                control.clear_notices()
            run.assert_called_with("makoctl", "mode", "-r", "ambar-clearing")

    def test_microphone_selection(self):
        for invalid in ("", "output.monitor", "bad source"):
            with self.assertRaises(ValueError):
                recorder.voice_command("test.flac", invalid)
        cmd = recorder.voice_command("test.flac", "alsa_input.test")
        self.assertEqual(cmd[cmd.index("-i") + 1], "alsa_input.test")
        self.assertEqual(cmd[-2:], ["flac", "test.flac"])
        self.assertNotEqual(recorder.VOICE_PIPE, recorder.PIPE)

    @unittest.skipUnless(
        hasattr(os, "pidfd_open")
        and shutil.which("ffmpeg")
        and shutil.which("ffprobe"),
        "Linux and FFmpeg required",
    )
    def test_local_audio_with_test_tone(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / "note.flac"
            cmd = recorder.voice_command(path, "test")
            cmd[cmd.index("pulse")] = "lavfi"
            cmd[cmd.index("test")] = "sine=frequency=440:duration=0.3"
            fifo = root / "voice.pipe"
            self.assertEqual(
                recorder.capture(cmd, lambda: None, fifo, root / "voice.log"), 0
            )
            self.assertFalse(fifo.exists())
            stream = json.loads(
                recorder.read(
                    "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(path)
                )
            )["streams"][0]
            self.assertEqual(
                (stream["codec_name"], stream["channels"], stream["sample_rate"]),
                ("flac", 1, "48000"),
            )
            self.assertGreater(float(stream["duration"]), 0)
