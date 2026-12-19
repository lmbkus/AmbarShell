import ast
import json
import re
import unittest
from pathlib import Path

import control
import preferences

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
CODE = ROOT / "ambar"


def fields(path):
    for row in path.read_text().splitlines():
        if row.startswith("| `"):
            yield [part.strip() for part in row.strip("|").split("|")]


class Handbook(unittest.TestCase):
    def test_local_links(self):
        pages = [
            *ROOT.glob("*.md"),
            *DOCS.rglob("*.md"),
            *(ROOT / ".github").rglob("*.md"),
        ]
        for page in pages:
            content = re.sub(r"```.*?```", "", page.read_text(), flags=re.S)
            for ref in re.findall(r'(?:\]\(|href="|src=")([^)"\s]+)', content):
                if re.match(r"^(?:https?://|mailto:)", ref):
                    continue
                name, _, anchor = ref.partition("#")
                target = (page.parent / name).resolve() if name else page
                with self.subTest(page=page.name, ref=ref):
                    self.assertTrue(target.is_relative_to(ROOT))
                    self.assertTrue(target.exists())
                    if anchor:
                        heads = re.findall(r"^#+ (.+)$", target.read_text(), re.M)
                        slugs = [
                            re.sub(r"[^\w -]", "", h.lower()).replace(" ", "-")
                            for h in heads
                        ]
                        self.assertIn(anchor, slugs)

    def test_release(self):
        version = (ROOT / "VERSION").read_text().strip()
        self.assertRegex(version, r"^\d+\.\d+\.\d+$")
        for file in (
            "README.md",
            "CHANGELOG.md",
            "sddm/ambar/metadata.desktop",
            f"docs/releases/{version}.md",
        ):
            self.assertIn(version, (ROOT / file).read_text())

    def test_preferences(self):
        doc = DOCS / "preferences.md"
        example = re.search(r"```json\n(.*?)\n```", doc.read_text(), re.S)
        self.assertIsNotNone(example)
        values = preferences.validate(json.loads(example[1]), strict=True)
        self.assertEqual(values, preferences.DEFAULTS)
        rows = list(fields(doc))
        self.assertEqual(len(rows), len(preferences.OPTIONS))
        for key, default, options, _ in rows:
            name = key.strip("`")
            self.assertEqual(json.loads(default.strip("`")), preferences.DEFAULTS[name])
            allowed = [json.loads(value) for value in re.findall(r"`([^`]+)`", options)]
            if name == "palette":
                for token, family, primary, secondary in fields(DOCS / "palettes.md"):
                    choice = token.strip("`")
                    entry = preferences.PALETTES[choice]
                    self.assertEqual(family, entry["group"])
                    self.assertEqual(primary.strip("`"), entry["colors"]["amber"])
                    self.assertEqual(secondary.strip("`"), entry["colors"]["ember"])
                    allowed.append(choice)
            self.assertEqual(allowed, preferences.OPTIONS[name])
        self.assertEqual({row[0].strip("`") for row in rows}, set(preferences.OPTIONS))

    def test_shortcuts(self):
        picker = (CODE / "shortcuts.txt").read_text().splitlines()
        entries = [tuple(re.split(r"\s{2,}", line, maxsplit=1)) for line in picker]
        handbook = [
            (key.strip("`"), text) for key, text in fields(DOCS / "shortcuts.md")
        ]
        self.assertCountEqual(handbook, entries)
        self.assertEqual(len({key for key, _ in entries}), len(entries))

    def test_packages(self):
        names = (ROOT / "packages.txt").read_text().splitlines()
        self.assertEqual(len(names), len(set(names)))
        self.assertCountEqual(
            [row[0].strip("`") for row in fields(DOCS / "dependencies.md")], names
        )

    def test_palette(self):
        colors = json.loads((CODE / "preset/palette.json").read_text())
        table = {
            name.strip("`"): rgb.strip("`")
            for name, rgb, _ in fields(DOCS / "themes.md")
        }
        self.assertEqual(table, colors)

    def test_action_reference(self):
        module = ast.parse((CODE / "control.py").read_text())
        dispatch = next(
            n
            for n in module.body
            if isinstance(n, ast.FunctionDef) and n.name == "dispatch"
        )
        actions = set(control.PAGES) | set(control.COMMANDS)
        for node in ast.walk(dispatch):
            if not isinstance(node, ast.Compare) or not isinstance(node.left, ast.Name):
                continue
            if node.left.id != "a":
                continue
            for rhs in node.comparators:
                if isinstance(rhs, ast.Constant) and isinstance(rhs.value, str):
                    actions.add(rhs.value)
                elif isinstance(rhs, ast.Tuple):
                    actions.update(ast.literal_eval(rhs))
        source = (DOCS / "commands.md").read_text().split("## Quickshell IPC")[0]
        rows = re.findall(r"^\| (`[^|]+)\|", source, re.M)
        listed = {key for row in rows for key in re.findall(r"`([^`]+)`", row)}
        self.assertSetEqual(actions, listed)
        self.assertLessEqual(set(control.ACTIONS.values()), actions)


if __name__ == "__main__":
    unittest.main()
