import json
import re
import unittest
from pathlib import Path

root = Path(__file__).resolve().parents[1]


class Release(unittest.TestCase):
    def test_links(self):
        for doc in root.rglob("*.md"):
            if doc.parts[-2] not in ("docs","es") and doc.parent != root:
                continue
            for link in re.findall(r"\]\(([^ )]+)\)", doc.read_text()):
                if not link.startswith(("https:", "http:", "#")):
                    self.assertTrue((doc.parent / link.split("#")[0]).exists(), (doc, link))

    def test_ui(self):
        ui = root / "ambar/ui"
        for name in ("LayoutPicker.qml", "Glyphs.js", "Emblem.qml", "AmbarLucide.ttf", "shell.qml"):
            self.assertGreater((ui / name).stat().st_size, 0)
        self.assertIn("edgeBackground", (ui / "EdgePane.qml").read_text())
        pad = (ui / "Pad.qml").read_text()
        self.assertIn("copyAll", pad)
        self.assertNotIn("saveNote", pad)

    def test_config(self):
        self.assertIn("ambargrid", (root / "hyprland.lua").read_text())
        for path in (root / "ambar/preset").glob("*.json"):
            json.loads(path.read_text())
        for path in (root / "ambar").rglob("*.py"):
            compile(path.read_bytes(), str(path), "exec")
