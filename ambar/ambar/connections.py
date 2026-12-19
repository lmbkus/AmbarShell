import os
import re
import subprocess as sp
import time
from contextlib import suppress

from picker import password, pick
from status import output

IWD = "net.connman.iwd"


def alert(text):
    sp.run(["notify-send", "-a", "Ambar", "Wi-Fi", text], check=False)


def iw_devices(bus, dbus):
    for path in ("/", "/net/connman/iwd"):
        try:
            manager = dbus.Interface(
                bus.get_object(IWD, path), "org.freedesktop.DBus.ObjectManager"
            )
            objects = manager.GetManagedObjects(timeout=4)
            if objects:
                return objects
        except dbus.DBusException:
            continue
    raise RuntimeError("iwd did not return any adapters.")


def iw_scan(bus, dbus, rescan=False):
    objects = iw_devices(bus, dbus)
    stations = [str(p) for p, info in objects.items() if IWD + ".Station" in info]
    if not stations:
        raise RuntimeError("No active Wi-Fi adapter was found.")
    rows = []
    for path in stations:
        station = dbus.Interface(bus.get_object(IWD, path), IWD + ".Station")
        device = objects[path].get(IWD + ".Device", {})
        name = str(device.get("Name", "Wi-Fi"))
        if rescan:
            with suppress(dbus.DBusException):
                station.Scan(timeout=4)
            props = dbus.Interface(
                bus.get_object(IWD, path), "org.freedesktop.DBus.Properties"
            )
            for _ in range(25):
                time.sleep(0.2)
                if not props.Get(IWD + ".Station", "Scanning", timeout=2):
                    break
            objects = iw_devices(bus, dbus)
        for network, signal in station.GetOrderedNetworks(timeout=3):
            data = objects.get(network, {}).get(IWD + ".Network", {})
            if not data.get("Name"):
                continue
            rows.append(
                dict(
                    name=str(data["Name"]),
                    device=name,
                    id=str(network),
                    station=station,
                    active=bool(data.get("Connected")),
                    kind=str(data.get("Type", "")).lower(),
                    strength=max(0, min(100, round(2 * (100 + int(signal) / 100)))),
                )
            )
    return rows


def iw_connect(bus, dbus, row):
    import dbus.service
    from gi.repository import GLib

    if row["active"]:
        row["station"].Disconnect(timeout=10)
        return True
    loop = GLib.MainLoop()
    network = dbus.Interface(bus.get_object(IWD, row["id"]), IWD + ".Network")
    owner = bus.get_name_owner(IWD)
    result = []

    class Cancelled(dbus.DBusException):
        _dbus_error_name = IWD + ".Agent.Error.Canceled"

    class Agent(dbus.service.Object):
        @dbus.service.method(
            IWD + ".Agent", in_signature="o", out_signature="s", sender_keyword="sender"
        )
        def RequestPassphrase(self, network, sender=None):
            if sender != owner or str(network) != row["id"]:
                raise Cancelled()
            value = password(row["name"])
            if not value:
                raise Cancelled()
            return value

        @dbus.service.method(IWD + ".Agent", in_signature="s", out_signature="")
        def Cancel(self, reason):
            pass

        @dbus.service.method(IWD + ".Agent", in_signature="", out_signature="")
        def Release(self):
            pass

    def finish(ok):
        result.append(ok)
        loop.quit()

    path = "/org/ambar/Wifi"
    agent = Agent(bus, path)
    manager = dbus.Interface(
        bus.get_object(IWD, "/net/connman/iwd"), IWD + ".AgentManager"
    )
    registered = False
    try:
        if row["kind"] == "psk":
            manager.RegisterAgent(path, timeout=4)
            registered = True
        network.Connect(
            reply_handler=lambda: finish(True),
            error_handler=lambda e: finish(False),
            timeout=90,
        )
        if not result:
            loop.run()
    finally:
        if registered:
            with suppress(dbus.DBusException):
                manager.UnregisterAgent(path, timeout=3)
        agent.remove_from_connection()
    return bool(result and result[0])


def nm_rows(text):
    seen = set()
    rows = []
    for line in text.splitlines():
        fields = re.split(r"(?<!\\):", line, maxsplit=5)
        if len(fields) != 6:
            continue
        active, device, bssid, signal, sec, name = [
            re.sub(r"\\(.)", r"\1", v) for v in fields
        ]
        if not signal.isdecimal() or not name or (name, device, sec) in seen:
            continue
        seen.add((name, device, sec))
        rows.append(
            dict(
                active=active == "*",
                device=device,
                id=bssid,
                strength=int(signal),
                name=name,
                kind="open" if sec in ("", "--") else sec,
            )
        )
    return rows


def nm_scan(rescan=False):
    listing = sp.run(
        [
            "nmcli",
            "-t",
            "-e",
            "yes",
            "-f",
            "IN-USE,DEVICE,BSSID,SIGNAL,SECURITY,SSID",
            "device",
            "wifi",
            "list",
            "--rescan",
            "yes" if rescan else "auto",
        ],
        capture_output=True,
        text=True,
        timeout=15,
        env={**os.environ, "LC_ALL": "C"},
    )
    if listing.returncode:
        raise RuntimeError("NetworkManager could not list Wi-Fi networks.")
    return nm_rows(listing.stdout)


def nm_connect(row):
    if row["active"]:
        return (
            sp.run(
                ["nmcli", "device", "disconnect", row["device"]],
                capture_output=True,
                timeout=20,
            ).returncode
            == 0
        )
    cmd = [
        "nmcli",
        "--wait",
        "22",
        "device",
        "wifi",
        "connect",
        row["id"],
        "ifname",
        row["device"],
    ]
    if sp.run(cmd, capture_output=True, timeout=25).returncode == 0:
        return True
    if row["kind"] == "open":
        return False
    key = password(row["name"])
    if not key:
        return False
    return (
        sp.run(
            ["nmcli", "--ask", *cmd[1:]],
            input=key + "\n",
            capture_output=True,
            text=True,
            timeout=32,
        ).returncode
        == 0
    )


def label(row):
    text = " ".join("".join(c for c in row["name"] if c.isprintable()).split())
    icon = (
        "●"
        if row["active"]
        else "󰤨"
        if row["strength"] > 65
        else "󰤥"
        if row["strength"] > 35
        else "󰤟"
    )
    security = "Open" if row["kind"] == "open" else "  " + row["kind"].upper()[:10]
    return (
        f"{icon}  {text[:26]:26} {row['strength']:3}%   {security:<13} {row['device']}"
    )


def menu():
    nm = output("systemctl", "is-active", "NetworkManager") == "active"
    if not nm:
        if output("systemctl", "is-active", "iwd") != "active":
            return alert("No active Wi-Fi service.")
        import dbus
        from dbus.mainloop.glib import DBusGMainLoop

        DBusGMainLoop(set_as_default=True)
        bus = dbus.SystemBus()
    rescan = False
    while True:
        rows = nm_scan(rescan) if nm else iw_scan(bus, dbus, rescan)
        rows.sort(key=lambda r: (not r["active"], -r["strength"]))
        if not rows and not rescan:
            rescan = True
            continue
        titles = [label(r) for r in rows] + ["󰑐  Refresh networks"]
        state = "NetworkManager" if nm else "iwd"
        idx, _ = pick(
            "Wi-Fi", titles, state + "   ·   ● Connected   ·   Enter to select"
        )
        if idx is None:
            return
        if idx == len(rows):
            rescan = True
            continue
        row = rows[idx]
        if row["active"]:
            if (
                pick("Connected", ["Keep connection", "Disconnect"], row["name"])[0]
                != 1
            ):
                return
        elif row["kind"] == "open":
            if pick("Open network", ["Cancel", "Connect"], row["name"])[0] != 1:
                return
        elif "8021x" in row["kind"].lower() or "802.1x" in row["kind"].lower():
            return alert("Enterprise Wi-Fi needs a configured profile.")
        connected = nm_connect(row) if nm else iw_connect(bus, dbus, row)
        if connected:
            alert("Disconnected" if row["active"] else "Connected")
        else:
            alert("Connection cancelled or unavailable.")
        return


def show():
    try:
        menu()
    except (ImportError, OSError, RuntimeError, sp.SubprocessError):
        alert("Check the Wi-Fi service, adapter and installed packages.")
    except Exception as exc:
        if type(exc).__module__.startswith("dbus"):
            alert("The Wi-Fi service could not complete this request.")
        else:
            raise
