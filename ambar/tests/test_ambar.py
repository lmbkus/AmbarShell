import fcntl
import json
import os
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import control
import preferences
import recorder
import theme


class Bundle(unittest.TestCase):
    def test_gallery_and_login_use_the_same_photo(self):
        self.assertEqual(
            list(theme.BUILTIN.values()), ["Bridge", "Dahlias", "Ink", "Crimson"]
        )
        self.assertEqual(set(theme.ROOT.glob("*.webp")), set(theme.BUILTIN))
        self.assertFalse(list(theme.ROOT.glob("*.png")))
        self.assertEqual(
            (theme.ROOT.parent / "sddm/ambar/flowers.webp").read_bytes(),
            (theme.ROOT / "dahlias.webp").read_bytes(),
        )
        for path in theme.BUILTIN:
            self.assertGreaterEqual(theme.read_image(path).width, 1920)

    def test_hex_format(self):
        for key in preferences.TINTS:
            for good in ("#1a2B3C", "#BBeEfF", "#000000"):
                data = {**preferences.DEFAULTS, key: good}
                self.assertEqual(preferences.validate(data, True)[key], good.lower())
            for bad in (
                "123456",
                "#987",
                "#00gg77",
                "#12345678",
                "#990000\n",
                None,
                True,
            ):
                with self.assertRaises(ValueError):
                    preferences.validate({**preferences.DEFAULTS, key: bad}, True)

    def test_launcher_text_contrast_and_scope(self):
        for tint, ink in (("#121212", "#ffffff"), ("#e7f6ff", "#000000")):
            with tempfile.TemporaryDirectory() as td:
                target = Path(td)
                opts = dict(preferences.DEFAULTS, launcherTint=tint, focused="#112233")
                theme.render(target, theme.DEFAULT, opts)
                for file in ("rofi.rasi", "picker.rasi"):
                    template = (target / file).read_text()
                    self.assertIn(tint, template)
                    self.assertIn("text-color: " + ink, template)
                    self.assertNotIn("@", template)
                for file in (
                    "fastfetch.jsonc",
                    "palette.json",
                    "colors.lua",
                    "kitty.conf",
                    "mako",
                ):
                    self.assertNotIn(tint, (target / file).read_text())
                self.assertIn("rgb(112233)", (target / "colors.lua").read_text())

    def test_fastfetch_in_every_palette(self):
        for scheme in preferences.PALETTES.values():
            c = scheme["colors"]
            cfg = theme.fastfetch(c)
            self.assertEqual(cfg["logo"]["color"]["2"], c["amber"])
            self.assertEqual(cfg["display"]["color"]["output"], c["fg"])
            self.assertIn("{#" + c["ember"] + "}", cfg["modules"][-1]["format"])

    def test_action_icons_and_no_markup_from_user(self):
        with patch("control.run") as run:
            run.return_value.returncode = 1
            control.select("Actions", control.ACTIONS)
            self.assertIn("-show-icons", run.call_args.args)
            rows = run.call_args.kwargs["input"].splitlines()
            self.assertEqual(len(rows), len(control.ACTIONS))
            self.assertTrue(all("\x00icon\x1f" in row for row in rows))
            control.choose("Windows", ["fake\x00icon\x1ftest"])
            self.assertNotIn("\0", run.call_args.kwargs["input"])

    def test_no_duplicate_kde_paths(self):
        dirs = f"{control.ACTIVE}/kde:/custom:/etc/xdg"
        with (
            patch.dict(os.environ, XDG_CONFIG_DIRS=dirs),
            patch("control.sp.Popen") as launch,
        ):
            control.dolphin()
        self.assertEqual(launch.call_args.kwargs["env"]["XDG_CONFIG_DIRS"], dirs)

    def test_selector_excludes_loopback(self):
        devices = [
            {"name": "out.monitor"},
            {"name": "aux", "properties": {"device.class": "monitor"}},
            {"name": "usb", "description": "Desk mic"},
            {"name": "internal"},
        ]
        with (
            patch("recorder.voice_started", return_value=0),
            patch("control.output", side_effect=[json.dumps(devices), "internal"]),
            patch("picker.pick", return_value=(1, False)) as pick,
            patch("control.notify"),
            patch("control.refresh"),
            patch("control.run") as run,
        ):
            run.return_value.returncode = 0
            control.select_audio(True)
            self.assertEqual(pick.call_args.args[1], ["●   internal", "    Desk mic"])
            run.assert_called_once_with("pactl", "set-default-source", "usb")

    def test_output_cancel(self):
        with (
            patch("control.output", side_effect=['[{"name":"headphones"}]', ""]),
            patch("picker.pick", return_value=(None, False)),
            patch("control.run") as run,
        ):
            control.select_audio(False)
            run.assert_not_called()

    def test_muted_input_never_unmuted(self):
        with (
            tempfile.TemporaryDirectory() as td,
            patch.object(recorder, "RUNTIME", Path(td)),
            patch("recorder.stop_voice", return_value=False),
            patch("recorder.shutil.which", return_value="tool"),
            patch("recorder.read", side_effect=["mic", "Volume: 0.80 [MUTED]"]),
            patch("recorder.capture") as capture,
        ):
            messages = []
            recorder.voice(messages.append, lambda: None)
            self.assertIn("muted", messages[0])
            capture.assert_not_called()

    def test_busy_recorder_prevents_exit(self):
        with (
            tempfile.TemporaryDirectory() as td,
            patch.object(recorder, "RUNTIME", Path(td)),
            patch("recorder.stop"),
            patch("recorder.stop_voice"),
        ):
            with (Path(td) / "voice.lock").open("w") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                self.assertFalse(recorder.finish_sessions(0))
            self.assertTrue(recorder.finish_sessions(0))

    @unittest.skipUnless(
        hasattr(os, "pidfd_open")
        and shutil.which("ffmpeg")
        and shutil.which("ffprobe"),
        "Linux with FFmpeg and ffprobe required",
    )
    def test_opus_round_trip(self):
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            target = tmp / "Voice note.opus"
            command = recorder.voice_command(target, "mic")
            command[command.index("pulse")] = "lavfi"
            command[command.index("mic")] = "sine=frequency=660:duration=0.36"
            code = recorder.capture(
                command, lambda: None, tmp / "pipe", tmp / "voice.log"
            )
            self.assertEqual(code, 0, (tmp / "voice.log").read_text())
            info = json.loads(
                recorder.read(
                    "ffprobe",
                    "-v",
                    "error",
                    "-show_streams",
                    "-of",
                    "json",
                    str(target),
                )
            )
            track = info["streams"][0]
            self.assertEqual(
                (track["codec_name"], track["sample_rate"], track["channels"]),
                ("opus", "48000", 1),
            )
            self.assertGreater(float(track["duration"]), 0.3)
