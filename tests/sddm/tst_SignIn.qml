import QtQuick
import QtTest

Item {
    width: 1280
    height: 800

    ListModel {
        id: users
        property int lastIndex: 0
        property string lastUser: "demo"
        ListElement { name: "demo" }
        ListElement { name: "operator" }
    }
    ListModel {
        id: sessions
        property int lastIndex: 0
        ListElement { name: "Hyprland" }
        ListElement { name: "Plasma" }
    }
    QtObject {
        id: keyboardState
        property int currentLayout: 0
        property bool capsLock: false
        property var layouts: [{shortName: "US"}, {shortName: "ES"}]
    }
    QtObject {
        id: mock
        property bool canReboot: true
        property bool canPowerOff: true
        signal loginFailed
        signal loginSucceeded
        signal authRequested(string username, string password, int session)
        signal powerRequested(string action)
        function login(username, password, session) { authRequested(username, password, session); }
        function reboot() { powerRequested("reboot"); }
        function powerOff() { powerRequested("powerOff"); }
    }
    Loader {
        id: greeter
        width: 1280
        height: 800
        Component.onCompleted: setSource("Main.qml", {
            greeterApi: mock, accounts: users, desktopSessions: sessions, keyboardState: keyboardState
        })
    }
    SignalSpy { id: auth; target: mock; signalName: "authRequested" }
    SignalSpy { id: power; target: mock; signalName: "powerRequested" }
    TestCase {
        name: "SddmTheme"
        when: windowShown && greeter.status !== Loader.Loading

        function field(name) {
            compare(greeter.status, Loader.Ready);
            const item = findChild(greeter.item, name);
            verify(!!item, name);
            return item;
        }

        function test_cardFitsScreen() {
            for (const size of [[640, 400], [1024, 600], [1280, 800], [1920, 1080], [2560, 1080]]) {
                greeter.width = size[0];
                greeter.height = size[1];
                const card = field("signInPanel");
                const corner = card.mapToItem(greeter, 0, 0);
                const end = card.mapToItem(greeter, card.width, card.height);
                verify(corner.y >= 42 && end.y <= greeter.height - 48, size.join("×"));
                verify(corner.x >= 16 && end.x <= greeter.width - 16, size.join("×"));
            }
            greeter.width = 1280;
            greeter.height = 800;
            tryCompare(field("sddmWallpaper"), "status", Image.Ready);
            verify(waitForRendering(greeter.item));
            grabImage(greeter.item).save("SDDM.png");
        }

        function test_loginAndRetry() {
            auth.clear();
            const password = field("password");
            compare(password.echoMode, TextInput.Password);
            compare(password.passwordMaskDelay, 0);
            field("session").currentIndex = 1;
            password.forceActiveFocus();
            password.text = "test-only";
            keyClick(Qt.Key_Return);
            compare(auth.count, 1, greeter.item.message + " · " + field("account").editText
                    + " · " + field("session").count + " sessions · focus " + password.activeFocus);
            compare(Array.from(auth.signalArguments[0]), ["demo", "test-only", 1]);
            compare(password.text, "");
            verify(greeter.item.pending);
            verify(!field("signIn").enabled);
            mock.loginFailed();
            verify(!greeter.item.pending);
            verify(password.activeFocus);
            verify(greeter.item.message.length > 0);
            field("session").currentIndex = 0;
        }

        function test_powerConfirmationAndKeyboard() {
            power.clear();
            const restart = field("restart");
            const shutDown = field("shutDown");
            const layout = field("keyboardLayout");
            verify(layout.visible, "Keyboard entries: " + layout.count);
            layout.activated(1);
            compare(keyboardState.currentLayout, 1);
            mouseClick(restart);
            compare(power.count, 0);
            mouseClick(shutDown);
            compare(power.count, 0);
            mouseClick(shutDown);
            compare(power.count, 1);
            compare(power.signalArguments[0][0], "powerOff");
            mouseClick(restart);
            mouseClick(restart);
            compare(power.count, 2);
            compare(power.signalArguments[1][0], "reboot");
        }
    }
}
