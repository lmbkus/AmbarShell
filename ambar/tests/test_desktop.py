import json
import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

import connections
import control
import picker
import status


class Desktop(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.state = Path(tmp.name)
        p = patch.object(control, "STATE", self.state)
        p.start()
        self.addCleanup(p.stop)

    def test_notices(self):
        active = [
            {
                "id": {"data": 12},
                "summary": "<b>Build</b> &amp; test",
                "body": "done",
                "actions": {"default": "Open"},
                "urgency": 2,
            }
        ]
        past = [{"id": 8, "app-name": "Files"}, {"id": "-a"}]
        with patch.object(
            status,
            "output",
            side_effect=[json.dumps({"data": [active]}), json.dumps(past)],
        ):
            result = status.notices()
        self.assertFalse(result["noticeError"])
        live, old = result["notices"]
        self.assertTrue(live["live"] and live["urgent"] and live["actionable"])
        self.assertEqual(live["title"], "Build & test")
        self.assertFalse(old["live"])
        self.assertEqual(old["app"], "Files")
        self.assertIsNone(status.collect("forget")["notices"])

    def test_bad_notification(self):
        with patch.object(control, "run") as run:
            with self.assertRaises(ValueError):
                control.dispatch("dismiss-note", "-a")
            run.assert_not_called()

    def test_clipboard_consent(self):
        with (
            patch.object(control, "spawn") as spawn,
            patch.object(control, "output", return_value=""),
            patch.object(control, "notify"),
            patch.object(picker, "pick", side_effect=[(None, False), (2, False)]),
        ):
            control.clip()
            control.history()
            spawn.assert_not_called()
            control.clip()
            self.assertEqual(spawn.call_count, 2)
            for call in spawn.call_args_list:
                self.assertIsNotNone(
                    re.fullmatch(control.watch_match(call.args[2]), " ".join(call.args))
                )

    def test_clipboard_actions(self):
        (self.state / "history").touch()
        row = b"7\tprivate text\n"
        out = [
            Mock(stdout=row),
            Mock(returncode=0),
            Mock(stdout=b"6\tpreview\n"),
            Mock(returncode=0, stdout=b"original\n"),
            Mock(returncode=0),
        ]
        with (
            patch.object(control, "history"),
            patch.object(control, "run", side_effect=out) as run,
            patch.object(picker, "pick", side_effect=[(0, True), (0, False)]),
        ):
            control.clip()
        self.assertEqual(run.call_args_list[1].args[-1], "delete")
        self.assertEqual(run.call_args_list[1].kwargs["input"], row)
        self.assertEqual(run.call_args_list[-1].kwargs["input"], b"original\n")
        self.assertEqual(control.clip_type(b"\x89PNG\r\n\x1a\n"), "image/png")

    def test_network_list(self):
        text = r"*:wlan1:AA\:BB\:CC\:DD\:EE\:FF:83:WPA2:Space\: Station"
        rows = connections.nm_rows(text + "\n" + text)
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["name"], "Space: Station")
        self.assertEqual(rows[0]["id"], "AA:BB:CC:DD:EE:FF")
        self.assertTrue(rows[0]["active"])

    def test_iwd_scan(self):
        device = "/wifi"
        name = connections.IWD
        objects = {
            device: {name + ".Device": {"Name": "wlan1"}, name + ".Station": {}},
            "/row": {
                name + ".Network": {"Name": "Sky", "Type": "psk", "Connected": True}
            },
        }
        dbus = Mock()
        dbus.Interface.return_value.GetOrderedNetworks.return_value = [("/row", -6300)]
        with patch.object(connections, "iw_devices", return_value=objects):
            (row,) = connections.iw_scan(Mock(), dbus)
        self.assertEqual(
            (row["name"], row["strength"], row["device"]), ("Sky", 74, "wlan1")
        )

    def test_filter(self):
        with patch.object(
            picker.sp, "run", return_value=Mock(stdout="0\n", returncode=10)
        ) as cmd:
            self.assertEqual(
                picker.pick("Items", ["hidden\ntext"], "Select", True), (0, True)
            )
            self.assertNotIn("hidden", " ".join(cmd.call_args.args[0]))
            self.assertEqual(cmd.call_args.kwargs["input"], "hidden text\n")
