import html
import subprocess as sp

from status import ROOT

BASE = [
    "rofi",
    "-no-config",
    "-theme",
    str(ROOT / "active/picker.rasi"),
    "-dmenu",
    "-no-history",
]


def pick(title, rows, message, delete=False):
    keys = ["-kb-custom-1", "Alt+d"] if delete else []
    menu = sp.run(
        [
            *BASE,
            "-i",
            "-no-custom",
            "-format",
            "i",
            "-p",
            title,
            "-mesg",
            html.escape(message),
            *keys,
        ],
        input="\n".join(" ".join(s.replace("\0", "").splitlines()) for s in rows)
        + "\n",
        text=True,
        stdout=sp.PIPE,
    )
    index = menu.stdout.strip()
    if menu.returncode in (0, 10) and index.isdecimal() and int(index) < len(rows):
        return int(index), menu.returncode == 10
    return None, False


def password(name):
    response = sp.run(
        [
            *BASE,
            "-password",
            "-p",
            "Wi-Fi",
            "-mesg",
            html.escape(name),
            "-theme-str",
            'entry { placeholder: "Network password"; } listview { enabled: false; }',
        ],
        input="",
        stdout=sp.PIPE,
        text=True,
    )
    return response.stdout.removesuffix("\n") if response.returncode == 0 else ""
