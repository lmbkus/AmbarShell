pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls
import "AmbarInk.js" as Ink
import "BridgePalette.js" as Bridge

Rectangle {
    id: screen
    width: 1600; height: 900
    color: paletteData.deep
    readonly property var paletteData: Ink.material(Bridge.colors())
    property var greeterApi: sddm
    property var accounts: userModel
    property var desktopSessions: sessionModel
    property var keyboardState: keyboard
    property date now: new Date()
    property string message: ""
    property bool pending: false
    readonly property real fit: Math.max(0.1, Math.min(1.06, (height - 106) / 396, (width - 40) / 468))

    Timer {
        interval: 1000
        repeat: true
        running: screen.visible
        onTriggered: screen.now = new Date()
    }
    function signIn() {
        if (pending) return;
        if (!account.editText.trim()) {
            message = qsTr("Enter your username");
            username.forceActiveFocus();
            return;
        }
        if (sessions.currentIndex < 0) {
            message = qsTr("Choose a session");
            return;
        }
        message = "";
        pending = true;
        screen.greeterApi.login(account.editText.trim(), password.text, sessions.currentIndex);
        password.clear();
    }
    Connections {
        target: screen.greeterApi
        function onLoginFailed() {
            screen.pending = false;
            screen.message = qsTr("Sign-in failed. Try again.");
            password.clear();
            password.forceActiveFocus();
        }
        function onLoginSucceeded() { password.clear(); }
    }

    Image {
        objectName: "sddmWallpaper"
        anchors.fill: parent
        source: "bridge.webp"
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.min(2560, Math.max(screen.width, screen.height * 16 / 9))
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(screen.paletteData.deep, 0.30) }
            GradientStop { position: 1; color: Qt.alpha(screen.paletteData.deep, 0.74) }
        }
    }
    component Label: Text {
        color: screen.paletteData.fg
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.Medium
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    component Field: Controls.TextField {
        padding: 0
        color: screen.paletteData.fg
        placeholderTextColor: screen.paletteData.dim
        background: null
        font.family: "Inter"
        font.pixelSize: 15
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        selectByMouse: true
    }
    component Selector: AmbarSelect {
        p: screen.paletteData
        height: 50
        leftPadding: 48; rightPadding: 16
        font.family: "Inter"
        font.pixelSize: 15
        textRole: "name"
        enabled: !screen.pending
    }
    component Glyph: Emblem {
        x: 15; anchors.verticalCenter: parent.verticalCenter
        color: screen.paletteData.focus
        font.pixelSize: 19
    }

    AmbarPanel {
        p: screen.paletteData
        anchors.top: parent.top
        anchors.topMargin: -1
        anchors.horizontalCenter: parent.horizontalCenter
        topLeftRadius: 0
        topRightRadius: 0
        width: 124
        height: 41
        Label {
            anchors.centerIn: parent
            text: "Ambar"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    AmbarPanel {
        id: panel
        objectName: "signInPanel"
        p: screen.paletteData
        anchors.centerIn: parent
        width: 468; height: 396
        scale: screen.fit
        AmbarHorizon {
            x: 16; y: 16; width: 436; height: 100
            paletteData: screen.paletteData; now: screen.now
        }
        Label {
            x: 32; y: 34; height: 19; width: 166
            text: Qt.formatDate(screen.now, "dddd, d MMMM")
            font.pixelSize: 12
        }
        Label {
            x: 29; y: 49; height: 54; width: 162
            text: Qt.formatTime(screen.now, "HH:mm")
            font.pixelSize: 43; font.letterSpacing: -1.8; font.weight: Font.DemiBold
            fontSizeMode: Text.Fit
        }
        Emblem {
            anchors.right: parent.right; anchors.rightMargin: 38; y: 53
            symbol: "lock-keyhole"; color: screen.paletteData.peach; font.pixelSize: 24
        }
        Selector {
            id: account
            objectName: "account"
            x: 22; y: 136; width: 424
            editable: true
            model: screen.accounts
            currentIndex: screen.accounts.lastIndex >= 0 && screen.accounts.lastIndex < count ? screen.accounts.lastIndex : -1
            contentItem: Field {
                id: username
                objectName: "username"
                text: account.editText
                placeholderText: qsTr("Username")
                Accessible.name: placeholderText
                onTextEdited: { screen.message = ""; password.clear(); }
                KeyNavigation.tab: password
            }
            Glyph { symbol: "circle-dot" }
            onActivated: { password.clear(); screen.message = ""; password.forceActiveFocus(); }
            onAccepted: password.forceActiveFocus()
        }
        Rectangle {
            x: 22; y: 196; width: 424; height: 54; radius: 11
            color: screen.paletteData.control
            border.color: screen.message ? screen.paletteData.coral
                : password.activeFocus ? screen.paletteData.focus : screen.paletteData.line
            Glyph { symbol: "lock-keyhole" }
            Field {
                id: password
                objectName: "password"
                x: 48; width: parent.width - 112; height: parent.height
                echoMode: TextInput.Password
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                placeholderText: qsTr("Password")
                Accessible.name: placeholderText
                enabled: !screen.pending
                onTextEdited: screen.message = ""
                onAccepted: screen.signIn()
                Keys.onEscapePressed: clear()
                KeyNavigation.tab: submit
            }
            Controls.Button {
                id: submit
                objectName: "signIn"
                anchors.right: parent.right; anchors.rightMargin: 7
                y: 7; width: 44; height: 40
                enabled: !screen.pending
                Accessible.name: qsTr("Sign in")
                background: Rectangle {
                    radius: 9
                    color: submit.hovered || submit.visualFocus ? screen.paletteData.focus : screen.paletteData.amber
                }
                contentItem: Emblem {
                    symbol: screen.pending ? "clock" : "chevron-right"
                    color: screen.paletteData.ink; font.pixelSize: 20
                }
                onClicked: screen.signIn()
                KeyNavigation.tab: sessions
            }
        }
        Label {
            x: 24; y: 250; height: 34; width: 420
            text: screen.message || (screen.keyboardState.capsLock ? qsTr("Caps Lock is on") : "")
            color: screen.message ? screen.paletteData.coral : screen.paletteData.focus
            font.pixelSize: 12
        }
        Rectangle { x: 22; y: 284; width: 424; height: 1; color: screen.paletteData.line }
        Label {
            x: 24; y: 295; height: 25
            text: qsTr("Desktop session")
            font.pixelSize: 12; color: screen.paletteData.dim
        }
        Selector {
            id: sessions
            objectName: "session"
            x: 22; y: 324; width: 424
            model: screen.desktopSessions
            currentIndex: screen.desktopSessions.lastIndex >= 0 && screen.desktopSessions.lastIndex < count ? screen.desktopSessions.lastIndex : (count ? 0 : -1)
            Glyph { symbol: "monitor" }
            KeyNavigation.tab: layouts.visible ? layouts : firstPower.visible ? firstPower : username
        }
    }
    AmbarSelect {
        id: layouts
        objectName: "keyboardLayout"
        p: screen.paletteData
        visible: count > 1
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 20
        width: 115; height: 42
        model: screen.keyboardState.layouts
        textRole: "shortName"
        currentIndex: screen.keyboardState.currentLayout
        onActivated: index => screen.keyboardState.currentLayout = index
        Accessible.name: qsTr("Keyboard layout")
        KeyNavigation.tab: firstPower.visible ? firstPower : username
    }
    component PowerButton: Controls.Button {
        id: power
        required property string glyph
        required property string title
        signal confirmed
        property bool armed: false
        width: 44
        height: 42
        enabled: !screen.pending
        Accessible.name: title
        Controls.ToolTip.visible: hovered || armed || visualFocus
        Controls.ToolTip.text: armed ? qsTr("Confirm") + " · " + title : title
        background: Rectangle {
            radius: 13
            border.color: screen.paletteData.line
            color: power.armed ? screen.paletteData.coral
                : power.hovered || power.visualFocus ? screen.paletteData.selected : screen.paletteData.bg
        }
        contentItem: Emblem {
            symbol: power.glyph
            color: power.armed ? screen.paletteData.ink : screen.paletteData.fg
            font.pixelSize: 19
        }
        Timer {
            id: disarm
            interval: 3000
            onTriggered: power.armed = false
        }
        onActiveFocusChanged: if (!activeFocus) armed = false
        onClicked: {
            if (armed) {
                armed = false;
                confirmed();
            } else {
                armed = true;
                disarm.restart();
            }
        }
    }
    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 20
        spacing: 8
        PowerButton {
            id: restart
            objectName: "restart"
            visible: screen.greeterApi.canReboot
            title: qsTr("Restart")
            glyph: "rotate-ccw"
            KeyNavigation.tab: shutDown.visible ? shutDown : username
            onConfirmed: screen.greeterApi.reboot()
        }
        PowerButton {
            id: shutDown
            objectName: "shutDown"
            visible: screen.greeterApi.canPowerOff
            title: qsTr("Shut down")
            glyph: "power"
            KeyNavigation.tab: username
            onConfirmed: screen.greeterApi.powerOff()
        }
    }
    readonly property Item firstPower: restart.visible ? restart : shutDown
    Component.onCompleted: {
        if (account.currentIndex < 0 && screen.accounts.lastUser) account.editText = screen.accounts.lastUser;
        if (account.editText.length) password.forceActiveFocus();
        else username.forceActiveFocus();
    }
}
