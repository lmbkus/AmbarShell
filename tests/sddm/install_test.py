from pathlib import Path
import runpy
from tempfile import TemporaryDirectory

module = runpy.run_path(str(Path(__file__).resolve().parents[2] / "portable/sddm.py"))
configure = module["configure"]
files = module["theme_files"]()

with TemporaryDirectory() as tmp:
    root = Path(tmp)
    themes = root / module["THEMES"]
    themes.mkdir(parents=True)
    config = root / "etc/sddm.conf.d"
    config.mkdir(parents=True)
    old = "[Theme]\nCurrent=previous\n"
    previous = config / "theme.conf"
    previous.write_text(old)
    selection = config / module["SELECTION"]

    configure(root)
    installed = themes / selection.read_text().split("=", 1)[1].strip()
    assert "QtVersion=6" in files["metadata.desktop"].decode()
    assert (installed.stat().st_mode & 0o777) == 0o755
    for name, content in files.items():
        assert (installed / name).read_bytes() == content
        assert (installed / name).stat().st_mode & 0o004
    configure(root)
    assert list(themes.iterdir()) == [installed]
    configure(root, restore=True)
    assert not selection.exists() and previous.read_text() == old

    for conflict in (root / "etc/sddm.conf", selection):
        conflict.write_text(old)
        try:
            configure(root)
        except ValueError:
            assert conflict.read_text() == old
        else:
            raise AssertionError(f"Replaced the previous theme in {conflict}")
        conflict.unlink()

    custom = installed / "Main.qml"
    custom.write_text("// A local edit\n")
    try:
        configure(root)
    except ValueError:
        assert custom.read_text() == "// A local edit\n"
        assert not selection.exists()
    else:
        raise AssertionError("Replaced a locally edited theme")
