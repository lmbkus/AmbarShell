import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]


class GuideCommands(unittest.TestCase):
    def test_bash_examples(self):
        pages = [*PROJECT.glob("*.md"), *(PROJECT / "docs").rglob("*.md")]
        for page in pages:
            commands = re.findall(r"^```bash\n(.*?)^```", page.read_text(), re.M | re.S)
            for block in commands:
                with self.subTest(page=page.name, command=block.splitlines()[0]):
                    subprocess.run(["bash", "-n"], input=block, text=True, check=True)

    @unittest.skipIf(os.geteuid() == 0, "Installer requires a regular account")
    def test_install_routes(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "dirname").symlink_to(shutil.which("dirname"))
            for name in ("sudo", "python3"):
                file = root / name
                file.write_text('#!/bin/bash\nprintf "%s\\n" "${0##*/}" "$@"\n')
                file.chmod(0o700)
            packages = (PROJECT / "packages.txt").read_text().splitlines()
            for mode, expected in [
                ("--check", ["python3", "install.py", "--check"]),
                ("--files-only", ["python3", "install.py"]),
                (
                    "--packages",
                    [
                        "sudo",
                        "pacman",
                        "-S",
                        "--needed",
                        *packages,
                        "python3",
                        "install.py",
                    ],
                ),
            ]:
                with self.subTest(mode=mode):
                    result = subprocess.check_output(
                        [shutil.which("bash"), str(PROJECT / "install.sh"), mode],
                        cwd=folder,
                        env={"HOME": folder, "PATH": folder},
                        text=True,
                    )
                    self.assertEqual(result.splitlines(), expected)
            (root / "sudo").write_text("#!/bin/bash\nexit 77\n")
            result = subprocess.run(
                [shutil.which("bash"), str(PROJECT / "install.sh"), "--packages"],
                env={"HOME": folder, "PATH": folder},
                cwd=folder,
                text=True,
                capture_output=True,
            )
            self.assertEqual(result.returncode, 77)
            self.assertEqual(result.stdout, "")
