import os
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

import recorder


class Recorder(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        for key, value in dict(
            RUNTIME=self.base,
            PIPE=self.base / "stop",
            LOG=self.base / "record.log",
            FOLDER=self.base / "video",
        ).items():
            swap = patch.object(recorder, key, value)
            swap.start()
            self.addCleanup(swap.stop)

    def test_screen_and_audio(self):
        with patch.object(
            recorder,
            "read",
            side_effect=[
                '[{"name":"DP-1"},{"focused":true,"name":"eDP-1"}]',
                "speaker",
                "3 speaker.monitor PipeWire\n4 mic PipeWire",
            ],
        ):
            cmd = recorder.command("video.mkv", None, True)
        self.assertIn("eDP-1", cmd)
        self.assertIn("--audio=speaker.monitor", cmd)
        self.assertNotIn("--audio=mic", cmd)

    def test_region(self):
        cmd = recorder.command("a file.mkv", "-10,10 641x485", False)
        self.assertIn("-10,10 640x484", cmd)
        self.assertFalse(any(x.startswith("--audio") for x in cmd))
        for box in ["", "1,1 1x100", "2,2 100x100 extra"]:
            with self.assertRaises(ValueError):
                recorder.region(box)

    def test_missing_output_does_not_fall_back_to_microphone(self):
        with patch.object(recorder, "read", return_value=""):
            with self.assertRaises(ValueError):
                recorder.command("video.mkv", "0,0 200x200", True)

    def test_cancel(self):
        with (
            patch("picker.pick", return_value=(None, False)),
            patch("recorder.shutil.which", return_value="tool"),
            patch("recorder.save") as save,
        ):
            recorder.menu(Mock(), Mock())
            save.assert_not_called()

    def test_stale_channel(self):
        os.mkfifo(recorder.PIPE)
        self.assertFalse(recorder.started())
        self.assertFalse(recorder.stop())

    def test_stop_only_managed_child(self):
        ready = self.base / "ready"
        program = (
            "import signal,sys,pathlib\n"
            "signal.signal(signal.SIGINT, lambda *_:sys.exit(0))\n"
            "pathlib.Path(sys.argv[1]).touch()\n"
            "signal.alarm(5)\nsignal.pause()"
        )

        def refresh():
            for _ in range(100):
                if ready.is_file():
                    break
                time.sleep(0.02)
            self.assertTrue(ready.exists())
            self.assertGreater(recorder.started(), 0)
            self.assertTrue(recorder.stop())

        self.assertEqual(
            recorder.capture([sys.executable, "-c", program, str(ready)], refresh), 0
        )
        self.assertFalse(recorder.PIPE.exists())
        self.assertFalse(recorder.stop())

    def test_failure_does_not_report_saved(self):
        notify = Mock()
        with (
            patch("recorder.capture", return_value=1),
            patch("recorder.read", return_value=""),
            patch("recorder.time.sleep"),
        ):
            recorder.save("0,0 1024x768", False, notify, Mock())
        self.assertIn("could not be verified", notify.call_args.args[0])
