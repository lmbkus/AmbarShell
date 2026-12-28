from contextlib import ExitStack
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
from types import SimpleNamespace
from unittest.mock import patch

root = Path(sys.argv[1])
if Path.home() != root.parent.parent / "home" or root.parent != Path(os.environ["XDG_CONFIG_HOME"]):
    raise RuntimeError("Run through scripts/verificar.sh")
sys.path.insert(0, str(root))
import control
import desktools
import status

actions = subprocess.check_output([
    "lua", str(Path(__file__).with_name("layout.lua")),
    str(root.parent / "hypr/hyprland.lua"), "--commands",
], text=True)
shell = (root / "ui/shell.qml").read_text()
tested = set()
with ExitStack() as stack:
    for name in ("control.spawn", "control.run", "control.ipc", "control.refresh",
                 "control.output", "control.notify", "control.network", "control.session_action",
                 "control.dolphin", "control.screenshot", "control.refresh_borders",
                 "control.restart_shell", "recorder.stop", "theme.change"):
        stack.enter_context(patch(name, return_value=True))
    control.output.return_value = "Volume: 0.65 [MUTED]"
    stack.enter_context(patch("control.backlight", return_value=("fixture", 40)))
    stack.enter_context(patch("control.shutil.which", return_value="/test"))
    stack.enter_context(patch("subprocess.Popen", side_effect=AssertionError("Unexpected external command")))
    for line in sorted(set(actions.splitlines())):
        if "\t" not in line:
            continue
        key, command = line.split("\t", 1)
        for branch in command.split(" || "):
            args = shlex.split(branch)
            if args[0] == "python3":
                assert args[1].endswith("/ambar/control.py"), branch
                control.dispatch(*args[2:])
            elif args[0] == "quickshell":
                assert args[3:6] == ["ipc", "call", "ambar"]
                match = re.search(r"function " + re.escape(args[6]) + r"\(([^)]*)\): void", shell)
                assert match, line
                assert len(args[7:]) == len([s for s in match[1].split(",") if s.strip()]), line
            else:
                assert args[0] == "notify-send" or args[:4] == ["umask", "077", "&&", "exec"], branch
        tested.add(key)
    assert len(tested) > 40
    control.session_action.assert_not_called()
    for operation in ("lock", "logout", "poweroff", "reboot"):
        control.dispatch("session-confirm", operation)
        control.session_action.assert_called_with(operation)
    control.dispatch("volume", "180")
    control.run.assert_called_with("wpctl", "set-volume", "-l", "1", control.SINK, "100%")
    control.dispatch("light", "-10")
    assert control.run.call_args.args[-1] == "3%"
    for args in [("layout", "unknown"), ("session-confirm", "unknown"), ("dismiss-note", "0")]:
        try:
            control.dispatch(*args)
        except ValueError:
            continue
        raise AssertionError(args)
print("Atajos con comandos de aplicación comprobados:", len(tested))

def result(stdout):
    return SimpleNamespace(returncode=0, stdout=stdout)

for empty in ("[]", "No running instances for the given path"):
    with patch("control.run", side_effect=[result(""), result('[{"id":1}]'), result(empty)]) as run, \
            patch("control.time.sleep"), patch("control.shell_start") as start:
        control.dispatch("restart")
        assert run.call_count == 3
        start.assert_called_once()

notice = {"id":{"data":42}, "app-name":"Test", "summary":"<b>Info</b>", "body":"A &amp; B",
          "urgency":{"data":2}, "actions":{"data":{"default":"Open"}}}
with patch("status.output", side_effect=[json.dumps({"data":[[notice]]}), "invalid"]):
    messages = status.notices()
    assert messages["noticeError"] and len(messages["notices"]) == 1
    entry = messages["notices"][0]
    assert entry["body"] == "A & B" and entry["urgent"] and entry["live"] and entry["actionable"]

day = {"date": "2028-02-29", "token": 29}
note = "Tarea · canción\nSegunda línea"
desktools.handle("day", {**day, "note": note})
stored = desktools.handle("day", day)
assert stored["note"] == note and day["date"] in stored["days"] and stored["token"] == 29
assert not desktools.handle("day", {**day, "note": ""})["days"]
for data in [{"date":"2027-02-29"}, {**day, "note":"á" * 524289}]:
    try:
        desktools.handle("day", data)
    except ValueError:
        continue
    raise AssertionError("Invalid date or oversized note accepted")
paths = [{"color":"#121212", "points":[[10,15],[60,30]]}]
desktools.handle("paint", {"paths": paths})
assert desktools.handle("paint", {})["paths"] == paths
assert Path(desktools.handle("export", {})["path"]).suffix == ".png"
print("Sesión simulada, reinicio, notificaciones, calendario y dibujo comprobados.")
