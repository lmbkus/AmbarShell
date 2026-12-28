import os
import sys
from pathlib import Path
import unittest
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0, sys.argv.pop(1))
import control
import preferences
import recorder

if Path.home() != Path(os.environ["XDG_CONFIG_HOME"]).parent / "home":
    raise RuntimeError("Run through scripts/verificar.sh")


class DesktopActionsTest(unittest.TestCase):
    @patch("control.session_action")
    @patch("control.notify")
    @patch("control.ipc", return_value=True)
    def test_power_uses_notch_confirmation(self, ipc, notify, session_action):
        control.dispatch("power")
        ipc.assert_called_once_with("session", "0")
        control.dispatch("logout")
        ipc.assert_called_with("session", "1")
        session_action.assert_not_called()
        ipc.return_value = False
        control.dispatch("logout")
        notify.assert_called_once()
        session_action.assert_not_called()
        control.dispatch("session-confirm", "reboot")
        session_action.assert_called_once_with("reboot")

    def test_retired_actions(self):
        for name in ("awake", "actions", "apps", "run", "session", "project", "switch", "timer"):
            with self.assertRaises(ValueError):
                control.dispatch(name)

    @patch("control.spawn")
    def test_audio_and_help(self, spawn):
        control.dispatch("audio-output")
        spawn.assert_called_with("pavucontrol", "--tab=3")
        control.dispatch("audio-input")
        spawn.assert_called_with("pavucontrol", "--tab=4")
        control.dispatch("help")
        spawn.assert_called_with("kitty", "--title", "Ambar · Shortcuts", "less",
                                 control.ROOT / "shortcuts.txt")

    @patch("control.notify")
    @patch("control.spawn")
    @patch("control.output")
    @patch("control.shutil.which", return_value="/test")
    def test_network_backends(self, _which, output, spawn, notify):
        output.return_value = "running"
        control.dispatch("network")
        spawn.assert_called_once_with("kitty", "--title", "Ambar · Network", "nmtui", "connect")
        output.side_effect = ["", "active"]
        control.dispatch("network")
        spawn.assert_called_with("kitty", "--title", "Ambar · Wi-Fi", "iwctl")
        output.side_effect = ["", "inactive"]
        control.dispatch("network")
        notify.assert_called_once()


class RecorderTest(unittest.TestCase):
    def test_legacy_preferences(self):
        prefs = preferences.validate({"voiceFormat": "opus", "fps": 24, "palette": "auto"})
        self.assertNotIn("voiceFormat", prefs)
        self.assertEqual(prefs["fps"], 24)
        self.assertEqual(preferences.validate(prefs, True), prefs)

    def test_reject_removed_modes(self):
        for mode in ("voice", "screen", "region", "silent"):
            with self.assertRaises(ValueError):
                control.dispatch("record", mode)

    @patch("recorder.monitor", return_value="DP-1")
    @patch("recorder.read")
    def test_system_audio(self, read, _monitor):
        for area, flag, value in [(None, "-o", "DP-1"), ("-20,4 801x601", "-g", "-20,4 800x600")]:
            read.side_effect = ["speakers", "0 mic input\n1 speakers.monitor output"]
            args = recorder.command("demo.mkv", area, preferences.DEFAULTS)
            self.assertEqual(args[args.index(flag) + 1], value)
            self.assertIn("--audio=speakers.monitor", args)
            self.assertIn("--audio-backend=pulse", args)
            self.assertNotIn("--audio=mic", args)
        read.side_effect = ["speakers", "0 mic input"]
        with self.assertRaisesRegex(ValueError, "output monitor"):
            recorder.command("demo.mkv", None, preferences.DEFAULTS)

    @patch("recorder.shutil.which", return_value="/test")
    @patch("recorder.save")
    @patch("recorder.sp.run")
    def test_region_and_cancel(self, run, save, _which):
        run.return_value = SimpleNamespace(returncode=1, stdout="")
        control.dispatch("record", "region-audio")
        save.assert_not_called()
        run.return_value = SimpleNamespace(returncode=0, stdout="10,20 600x400\n")
        control.dispatch("record", "region-audio")
        save.assert_called_once_with("10,20 600x400", control.notify, control.refresh)
        run.reset_mock()
        control.dispatch("record", "screen-audio")
        run.assert_not_called()
        save.assert_called_with(None, control.notify, control.refresh)

    @patch("recorder.command", return_value=["wf-recorder"])
    @patch("recorder.capture", return_value=0)
    @patch("recorder.time.sleep")
    @patch("recorder.read")
    def test_verify_streams(self, read, *_mocks):
        messages = []
        for streams in ("video", "video\naudio"):
            read.return_value = streams
            recorder.save(None, messages.append, lambda: None)
        self.assertIn("audio is missing", messages[0])
        self.assertTrue(messages[1].startswith("Saved to"))


if __name__ == "__main__":
    unittest.main()
