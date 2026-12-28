import os
from pathlib import Path

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

PLAYER = "org.mpris.MediaPlayer2.Player"
ROOT = "org.mpris.MediaPlayer2"
PROPS = dbus.PROPERTIES_IFACE


class Player(dbus.service.Object):
    state = "Playing"

    @dbus.service.method(PROPS, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        if interface == ROOT:
            return {"Identity": "AmbarTest", "CanQuit": False, "CanRaise": False,
                    "SupportedUriSchemes": dbus.Array([], signature="s"),
                    "SupportedMimeTypes": dbus.Array([], signature="s")}
        if interface != PLAYER:
            return {}
        return {
            "PlaybackStatus": self.state, "CanPlay": True, "CanPause": True,
            "CanControl": True, "CanSeek": False, "CanGoPrevious": False, "CanGoNext": False,
            "Position": dbus.Int64(0), "Volume": 1.0, "Rate": 1.0,
            "Metadata": dbus.Dictionary({
                "mpris:trackid": dbus.ObjectPath("/test/track"),
                "xesam:title": "Audio test", "mpris:length": dbus.Int64(60000000)
            }, signature="sv")
        }

    @dbus.service.method(PROPS, in_signature="ss", out_signature="v")
    def Get(self, interface, prop):
        return self.GetAll(interface)[prop]

    @dbus.service.signal(PROPS, signature="sa{sv}as")
    def PropertiesChanged(self, interface, values, removed):
        pass

    @dbus.service.method(PLAYER)
    def PlayPause(self):
        self.state = "Paused" if self.state == "Playing" else "Playing"
        self.PropertiesChanged(PLAYER, {"PlaybackStatus": self.state}, [])


if __name__ == "__main__":
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    assert runtime.parent == Path.cwd() and runtime.parent.name.startswith("aw.")
    DBusGMainLoop(set_as_default=True)
    name = dbus.service.BusName(ROOT + ".AmbarTest", dbus.SessionBus())
    player = Player(name, "/org/mpris/MediaPlayer2")
    GLib.MainLoop().run()
