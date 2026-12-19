import importlib.util
import os
import tempfile
import unittest
from pathlib import Path

import control
import preferences

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

UI = Path(__file__).resolve().parents[1] / "ambar/ui"
HAS_QT = importlib.util.find_spec("PySide6") is not None
if HAS_QT:
    from PySide6.QtCore import QObject, QPoint, Qt, QUrl
    from PySide6.QtGui import QColor, QGuiApplication, QImage
    from PySide6.QtQuick import QQuickItem, QQuickView
    from PySide6.QtTest import QTest


@unittest.skipUnless(HAS_QT, "Install PySide6-Essentials to run the offscreen checks")
class Motion(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QGuiApplication.instance() or QGuiApplication([])

    def view(self, name, w, h, initial=None):
        self.window = QQuickView()
        self.window.setResizeMode(QQuickView.SizeRootObjectToView)
        if initial:
            self.window.setInitialProperties(initial)
        self.window.setSource(QUrl.fromLocalFile(str(UI / name)))
        self.assertFalse(self.window.errors(), self.window.errors())
        self.window.resize(w, h)
        self.window.show()
        self.addCleanup(self.release)
        QTest.qWait(60)
        return self.window.rootObject()

    def release(self):
        self.window.close()
        self.window.setSource(QUrl())
        self.app.processEvents()

    def wait_for(self, condition, limit=3000):
        for _ in range(limit // 20):
            if condition():
                return
            QTest.qWait(20)
        self.fail("The requested state was not reached")

    def test_sddm_failure_clears_password(self):
        theme = UI.parents[1] / "sddm/ambar/Main.qml"
        with tempfile.TemporaryDirectory() as tmp:
            demo = Path(tmp) / "Sample.qml"
            fake_models = """
    id: page
    property var userModel: ListModel {
        property int lastIndex: 0
        property string lastUser: "demo"
        ListElement { name: "demo" }
    }
    property var sessionModel: ListModel {
        property int lastIndex: 0
        ListElement { name: "Hyprland" }
    }
    property QtObject sddm: QtObject {
        property bool canPowerOff: false
        property bool canReboot: false
        signal loginFailed()
        signal loginSucceeded()
        function login(n,p,i) { if (n === "demo" && i === 0 && p === "sample") loginFailed(); }
    }"""
            demo.write_text(
                theme.read_text()
                .replace("id: page", fake_models)
                .replace("flowers.webp", theme.with_name("flowers.webp").as_uri())
            )
            page = self.view(demo, 1600, 900)
            field = page.findChild(QQuickItem, "password")
            self.assertEqual(field.property("placeholderText"), "Password")
            field.setProperty("text", "sample")
            page.submit()
            self.assertEqual(field.property("text"), "")
            self.assertIn("Sign-in failed", page.property("message"))
            self.assertFalse(page.property("busy"))

    def test_sddm_manual_account_and_missing_session(self):
        template = UI.parents[1] / "sddm/ambar/Main.qml"
        models = """
    id: page
    property var userModel: ListModel { property int lastIndex: -1; property string lastUser: "" }
    property var sessionModel: ListModel { property int lastIndex: -1 }
    property QtObject sddm: QtObject {
        property bool canPowerOff: false
        property bool canReboot: false
        signal loginFailed()
        signal loginSucceeded()
    }"""
        with tempfile.TemporaryDirectory() as tmp:
            demo = Path(tmp) / "Login.qml"
            demo.write_text(
                template.read_text()
                .replace("id: page", models)
                .replace("flowers.webp", template.with_name("flowers.webp").as_uri())
            )
            page = self.view(demo, 1024, 600)
            page.submit()
            self.assertIn("username", page.property("message"))
            acc = page.findChild(QQuickItem, "account")
            for key in [Qt.Key_D, Qt.Key_E, Qt.Key_M, Qt.Key_O]:
                QTest.keyClick(self.window, key)
            self.assertEqual(acc.property("editText").lower(), "demo")
            page.submit()
            self.assertEqual(page.property("message"), "Choose a session")
            self.assertFalse(page.property("busy"))

    def test_inbox_requires_confirmation(self):
        drawer = self.view("Drawer.qml", 338, 705)
        drawer.setProperty("speed", 0)
        drawer.setProperty(
            "stats",
            {
                "notices": [
                    dict(
                        id=5,
                        app="Mail",
                        title="Alert",
                        body="Sample",
                        live=True,
                        urgent=False,
                        actionable=False,
                    )
                ]
            },
        )
        drawer.setProperty("active", True)
        calls = []
        drawer.invoke.connect(lambda a, b: calls.append(a))
        button = drawer.findChild(QQuickItem, "clearInbox")
        self.wait_for(lambda: drawer.property("progress") == 1)
        point = button.mapToScene(button.boundingRect().center()).toPoint()
        QTest.mouseClick(self.window, Qt.LeftButton, pos=point)
        self.assertEqual(calls, [])
        self.assertTrue(drawer.property("confirmClear"))
        drawer.setProperty("active", False)
        self.assertFalse(drawer.property("confirmClear"))
        drawer.setProperty("active", True)
        for _ in range(2):
            QTest.mouseClick(self.window, Qt.LeftButton, pos=point)
        self.assertEqual(calls, ["clear-notices"])

    def test_session_confirmation(self):
        import theme

        ui = self.view(
            "Session.qml", 1600, 900, {"paletteData": theme.DEFAULT, "choice": 1}
        )
        calls = []
        ui.execute.connect(calls.append)
        QTest.keyClick(self.window, Qt.Key_Return)
        self.assertTrue(ui.property("confirm"))
        self.assertFalse(calls)
        QTest.keyClick(self.window, Qt.Key_Right)
        self.assertFalse(ui.property("confirm"))
        for _ in range(2):
            QTest.keyClick(self.window, Qt.Key_Return)
        self.assertEqual(calls, ["reboot"])

    def test_recording_indicator_and_stop(self):
        bar = self.view("Surface.qml", 1366, 376)
        bar.setProperty(
            "stats", {"recording": bar.property("now").toMSecsSinceEpoch() - 73000}
        )
        bar.setProperty("song", "Track")
        self.assertEqual(bar.property("elapsed"), "1:13")
        badge = bar.findChild(QQuickItem, "recordBadge")
        self.assertIn("REC  1:13", badge.property("text"))
        self.assertEqual(bar.property("trackLabel"), "")
        bar.open(0)
        self.wait_for(lambda: bar.property("reveal") == 1)

        def walk(obj):
            yield obj
            for child in obj.childItems():
                yield from walk(child)

        stop = next(c for c in walk(bar) if c.objectName() == "recordButton")
        self.assertEqual(stop.property("label"), "Stop")
        invoked = []
        bar.invoke.connect(lambda a, b: invoked.append(a))
        target = stop.mapToScene(stop.boundingRect().center()).toPoint()
        QTest.mouseClick(self.window, Qt.LeftButton, pos=target)
        self.assertEqual(invoked, ["record-stop"])
        bar.setProperty("stats", {"recording": 0})
        self.assertEqual(bar.property("trackLabel"), "Track")
        self.assertEqual(bar.property("recording"), False)

    def test_voice_note_button(self):
        bar = self.view("Surface.qml", 1366, 376)
        bar.setProperty(
            "stats", {"voice": bar.property("now").toMSecsSinceEpoch() - 73000}
        )
        bar.setProperty("song", "Track")
        self.assertEqual(bar.property("micElapsed"), "1:13")
        badge = bar.findChild(QQuickItem, "recordBadge")
        self.assertIn("MIC  1:13", badge.property("text"))
        self.assertEqual(bar.property("trackLabel"), "")
        bar.open(0)
        self.wait_for(lambda: bar.property("reveal") == 1)

        def walk(obj):
            yield obj
            for child in obj.childItems():
                yield from walk(child)

        stop = next(c for c in walk(bar) if c.objectName() == "voiceButton")
        self.assertEqual(stop.property("label"), "Save")
        invoked = []
        bar.invoke.connect(lambda a, b: invoked.append(a))
        target = stop.mapToScene(stop.boundingRect().center()).toPoint()
        QTest.mouseClick(self.window, Qt.LeftButton, pos=target)
        self.assertEqual(invoked, ["voice"])
        bar.setProperty("stats", {"voice": 0})
        self.assertEqual(bar.property("trackLabel"), "Track")
        self.assertEqual(bar.property("voice"), False)

    def test_overview_default_and_shortcuts(self):
        bar = self.view("Surface.qml", 1366, 376)
        for song in ("", "Coastal Lights"):
            bar.setProperty("song", song)
            clock = bar.findChild(QQuickItem, "notchTime")
            self.assertEqual(clock.property("text"), bar.property("clockText"))
            self.assertTrue(clock.isVisible())
            QTest.mouseClick(self.window, Qt.LeftButton, pos=QPoint(683, 20))
            self.assertEqual(bar.property("page"), 0)
            self.wait_for(lambda: bar.property("reveal") == 1)
            QTest.keyClick(self.window, Qt.Key_Escape)
            self.wait_for(lambda: not bar.property("opening"))
            self.assertEqual(bar.property("shownPage"), 0)
        bar.toggle(control.PAGES["center"])
        self.assertEqual(bar.property("page"), 0)
        for key, expected in (
            ("gallery", 2),
            ("player", 1),
            ("overview", 0),
            ("system", 3),
        ):
            bar.toggle(control.PAGES[key])
            self.assertEqual(bar.property("page"), expected)
        bar.toggle(control.PAGES["center"])
        self.assertFalse(bar.property("expanded"))

    def test_settings_button_and_notch(self):
        bar = self.view("Surface.qml", 1366, 376)
        opened = []
        bar.settingsRequested.connect(lambda: opened.append(True))
        gear = bar.findChild(QQuickItem, "settingsButton")
        QTest.mouseClick(
            self.window,
            Qt.LeftButton,
            pos=gear.mapToScene(gear.boundingRect().center()).toPoint(),
        )
        self.assertEqual(opened, [True])
        bar.setProperty(
            "prefs",
            dict(
                preferences.DEFAULTS,
                first=3,
                seconds=True,
                hour12=True,
                motion=0,
                feedback=0,
                track=False,
            ),
        )
        self.assertRegex(bar.property("clockText"), r"^\d{1,2}:\d\d:\d\d [AP]M$")
        bar.showOsd("Volume")
        self.assertFalse(bar.property("osd"))
        bar.setProperty("song", "Example")
        self.assertEqual(bar.property("trackLabel"), "")
        QTest.mouseClick(self.window, Qt.LeftButton, pos=QPoint(683, 20))
        self.assertEqual(bar.property("page"), 3)
        self.wait_for(lambda: bar.property("reveal") == 1)

    def test_bell_opens_drawer_outside_the_notch(self):
        bar = self.view("Surface.qml", 1366, 376)
        opened = []
        bar.drawerRequested.connect(lambda: opened.append(True))
        bell = bar.findChild(QQuickItem, "bellButton")
        QTest.mouseClick(
            self.window,
            Qt.LeftButton,
            pos=bell.mapToScene(bell.boundingRect().center()).toPoint(),
        )
        self.assertEqual(opened, [True])
        bar.open(0)
        bar.open(4)
        self.assertEqual(opened, [True, True])
        self.assertEqual(bar.property("page"), -1)

    def test_drawer_slide_and_dismissal(self):
        drawer = self.view("Drawer.qml", 338, 705)
        body = drawer.findChild(QQuickItem, "drawerBody")
        drawer.setProperty("startMode", 2)
        self.assertEqual(body.x(), 338)
        drawer.setProperty("active", True)
        self.wait_for(lambda: body.x() == 0)
        self.assertEqual(drawer.property("mode"), 2)
        drawer.close.connect(lambda: drawer.setProperty("active", False))
        QTest.keyClick(self.window, Qt.Key_Escape)
        self.wait_for(lambda: not drawer.property("shown"))
        self.assertEqual(body.x(), 338)

    def test_settings_controls(self):
        panel = self.view("Settings.qml", 1024, 640)
        panel.setProperty("defaults", preferences.DEFAULTS)
        panel.setProperty("original", preferences.DEFAULTS)
        panel.setProperty("stats", {"palettes": preferences.PALETTES})
        self.wait_for(
            lambda: panel.findChild(QQuickItem, "settingsCard").opacity() == 1
        )
        QTest.qWait(190)

        def hit(name):
            def walk(parent):
                yield parent
                for child in parent.childItems():
                    yield from walk(child)

            item = next((c for c in walk(panel) if c.objectName() == name), None)
            self.assertIsNotNone(item, name)
            QTest.mouseClick(
                self.window,
                Qt.LeftButton,
                pos=item.mapToScene(item.boundingRect().center()).toPoint(),
            )
            QTest.qWait(20)

        def values():
            v = panel.property("draft")
            return v.toVariant() if hasattr(v, "toVariant") else v

        for i, field, key, expected in [
            (0, "accent5", "accent", "#8ac5ff"),
            (1, "switch_seconds", "seconds", True),
            (2, "first3", "first", 3),
            (3, "poll2", "poll", 30),
            (4, "spaces2", "spaces", "vertical"),
            (5, "switch_preview", "preview", False),
            (6, "fps0", "fps", 15),
        ]:
            hit("nav" + str(i))
            hit(field)
            self.assertEqual(values()[key], expected)
        QTest.keyClick(self.window, Qt.Key_8)
        self.assertEqual(panel.property("section"), 7)
        for name in (
            "Sunset",
            "Garnet",
            "Petal",
            "Iris",
            "Tokyo Night",
            "Rambla",
            "Sage",
            "Ash",
        ):
            hit("family-" + preferences.PALETTES[name]["group"])
            hit("palette-" + name)
            self.assertEqual(values()["palette"], name)
            self.assertEqual(values()["accent"], "auto")
        hit("palette-auto")
        QTest.keyClick(self.window, Qt.Key_9)
        self.assertEqual(panel.property("section"), 8)
        for key in preferences.TINTS:
            hit("detail-" + key + "-5")
            self.assertEqual(values()[key], "#8baaff")
        self.assertEqual(values()["palette"], "auto")
        self.assertTrue(panel.property("dirty"))
        committed = []
        panel.commit.connect(lambda v: committed.append(v))
        hit("applyButton")
        self.assertEqual(len(committed), 1)
        hit("resetSettings")
        self.assertEqual(values(), preferences.DEFAULTS)
        self.assertFalse(panel.property("dirty"))
        cancelled = []
        panel.cancel.connect(lambda: cancelled.append(True))
        QTest.keyClick(self.window, Qt.Key_Escape)
        self.assertTrue(cancelled)

    def test_hex_input_and_restoring_auto(self):
        panel = self.view(
            "Settings.qml",
            1366,
            768,
            {
                "original": preferences.DEFAULTS,
                "defaults": preferences.DEFAULTS,
                "section": 8,
                "stats": {"palettes": preferences.PALETTES},
            },
        )
        QTest.qWait(250)

        def child(item, name):
            if item.objectName() == name:
                return item
            for node in item.childItems():
                found = child(node, name)
                if found:
                    return found

        def click(name):
            item = child(panel, name)
            self.assertIsNotNone(item)
            pt = item.mapToScene(item.boundingRect().center()).toPoint()
            QTest.mouseClick(self.window, Qt.LeftButton, pos=pt)

        click("hex-focused")
        QTest.keyClick(self.window, Qt.Key_A, Qt.ControlModifier)
        for letter in "1a2b3c":
            QTest.keyClick(self.window, getattr(Qt, "Key_" + letter.upper()))
        self.assertEqual(panel.property("section"), 8)
        self.assertEqual(panel.property("draft").toVariant()["focused"], "#1a2b3c")
        QTest.keyClick(self.window, Qt.Key_Return)
        click("detail-focused-0")
        self.assertEqual(panel.property("draft").toVariant()["focused"], "auto")

    def test_inbox_keyboard_confirmation(self):
        drawer = self.view("Drawer.qml", 338, 650, {"speed": 0})
        drawer.setProperty(
            "stats",
            {
                "notices": [
                    dict(
                        id=18,
                        app="Chat",
                        title="Test",
                        body="",
                        live=False,
                        urgent=False,
                        actionable=False,
                    )
                ]
            },
        )
        drawer.setProperty("active", True)
        calls = []
        drawer.invoke.connect(lambda action, arg: calls.append(action))
        QTest.keyClick(self.window, Qt.Key_Delete, Qt.ControlModifier)
        self.assertTrue(drawer.property("confirmClear"))
        QTest.keyClick(self.window, Qt.Key_Escape)
        self.assertFalse(drawer.property("confirmClear"))
        self.assertFalse(calls)
        for _ in range(2):
            QTest.keyClick(self.window, Qt.Key_Delete, Qt.ControlModifier)
        self.assertEqual(calls, ["clear-notices"])

    def test_reverse_notch_without_jump(self):
        bar = self.view("Surface.qml", 1600, 376)
        movement = bar.findChild(QObject, "revealAnimation")
        bar.setProperty("prefs", {"motion": 520})
        bar.open(0)
        self.wait_for(lambda: bar.property("reveal") > 0.1)
        position = bar.property("reveal")
        self.assertLess(position, 1)
        bar.open(-1)
        self.assertAlmostEqual(position, bar.property("reveal"))
        self.assertLess(movement.property("duration"), 520)
        bar.open(3)
        self.assertAlmostEqual(position, bar.property("reveal"))
        self.wait_for(lambda: not bar.property("inMotion"))
        self.assertEqual(bar.property("reveal"), 1)

    def test_reverse_drawer_without_jump(self):
        drawer = self.view("Drawer.qml", 338, 837)
        movement = drawer.findChild(QObject, "drawerSlide")
        drawer.setProperty("speed", 520)
        drawer.setProperty("active", True)
        self.wait_for(lambda: drawer.property("progress") > 0.1)
        position = drawer.property("progress")
        self.assertLess(position, 1)
        drawer.setProperty("active", False)
        self.assertAlmostEqual(position, drawer.property("progress"))
        self.assertLess(movement.property("duration"), 338)
        self.wait_for(lambda: not drawer.property("shown"))

    def test_return_to_geometry(self):
        bar = self.view("Surface.qml", 1024, 376)
        sides = [bar.findChild(QQuickItem, n) for n in ("workspaces", "indicators")]
        notch = bar.findChild(QQuickItem, "notch")
        for width in (1024, 1280, 1366, 1600, 1920):
            self.window.resize(width, 376)
            QTest.qWait(50)
            before = [(b.x(), b.width()) for b in sides]
            bar.open(3)
            self.wait_for(lambda: bar.property("reveal") == 1)
            self.assertTrue(all(b.isVisible() for b in sides))
            self.assertLess(sides[0].x() + sides[0].width(), notch.x() - 19)
            self.assertGreater(sides[1].x(), notch.x() + notch.width() + 19)
            bar.open(-1)
            self.wait_for(lambda: not bar.property("opening"))
            self.assertEqual([(b.x(), b.width()) for b in sides], before)
            self.assertEqual(bar.height(), 376)
            self.assertEqual(notch.x() + notch.width() / 2, width / 2)
            self.assertEqual(notch.height(), 40)

    def test_wallpaper_sequence(self):
        wall = self.view("Wallpaper.qml", 640, 360)
        with tempfile.TemporaryDirectory() as directory:
            paths = []
            for number, shade in enumerate(("#bb5511", "#2255aa", "#883355")):
                picture = QImage(96, 54, QImage.Format_RGB32)
                picture.fill(QColor(shade))
                path = Path(directory) / f"{number}.png"
                self.assertTrue(picture.save(str(path)))
                paths.append(path.as_uri())
            wall.setProperty("requested", paths[0])
            self.wait_for(lambda: wall.property("displayed") == paths[0])
            wall.setProperty("hold", True)
            wall.setProperty("requested", paths[1])
            QTest.qWait(170)
            self.assertFalse(wall.property("moving"))
            self.assertEqual(wall.property("displayed"), paths[0])
            wall.setProperty("hold", False)
            self.wait_for(lambda: wall.property("moving"))
            wall.setProperty("requested", paths[0])
            wall.setProperty("requested", paths[2])
            self.wait_for(
                lambda: (
                    wall.property("displayed") == paths[2]
                    and not wall.property("moving")
                ),
                5000,
            )
            self.assertEqual(wall.property("incoming"), -1)
            self.assertEqual(
                self.window.grabWindow().pixelColor(320, 180).name(), "#883355"
            )
