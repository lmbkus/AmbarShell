import io
import json
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

import preferences
import status
import theme


class Idle(unittest.TestCase):
    def test_unchanged_ticks_are_silent(self):
        stream = io.StringIO()
        with (
            patch.object(status, "sample", return_value={"ram": "2 GiB"}),
            patch.object(
                preferences, "load", return_value=preferences.DEFAULTS
            ) as load,
            patch.object(status, "appearance", return_value={"name": "Sunset"}),
            patch.object(status, "output") as external,
            redirect_stdout(stream),
        ):
            status.stream(["init native", *(["tick native"] * 60)])
        external.assert_not_called()
        load.assert_called_once_with()
        self.assertEqual(
            json.loads(stream.getvalue()),
            [
                "init",
                {
                    "ram": "2 GiB",
                    "name": "Sunset",
                    "preferences": preferences.DEFAULTS,
                    "defaults": preferences.DEFAULTS,
                    "palettes": preferences.PALETTES,
                },
            ],
        )

    def test_emit_only_changed_fields(self):
        stream = io.StringIO()
        with (
            patch.object(
                status,
                "sample",
                side_effect=[
                    {"ram": "2 GiB", "pct": 47},
                    {"ram": "2 GiB", "pct": 46},
                ],
            ),
            redirect_stdout(stream),
        ):
            status.stream(["tick", "tick"])
        self.assertEqual(
            json.loads(stream.getvalue().splitlines()[1]), ["tick", {"pct": 46}]
        )

    def test_osd_repeats_at_limit(self):
        stream = io.StringIO()
        with (
            patch.object(status, "brightness", return_value=100),
            redirect_stdout(stream),
        ):
            status.stream(["light", "light"])
        self.assertEqual(
            [json.loads(x) for x in stream.getvalue().splitlines()],
            [["light", {"light": 100}], ["light", {}]],
        )

    def test_audio_fallback(self):
        with patch.object(status, "output", return_value="Volume: 0.65 [MUTED]") as cmd:
            self.assertEqual(status.collect("volume native"), {})
            cmd.assert_not_called()
            self.assertEqual(status.collect("volume"), {"volume": 65, "muted": True})

    def test_quiet_only_on_request(self):
        with (
            patch.object(status, "sample", return_value={}),
            patch.object(status, "output", return_value="do-not-disturb") as cmd,
        ):
            status.collect("tick")
            cmd.assert_not_called()
            self.assertTrue(status.collect("system")["quiet"])
            cmd.assert_called_once_with("makoctl", "mode")

    def test_preset_color_data(self):
        for path in theme.BUILTIN:
            self.assertEqual(set(theme.colors(path, None)), set(theme.DEFAULT))
