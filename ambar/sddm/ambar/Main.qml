import QtQuick
import QtQuick.Controls.Basic

Rectangle {
    id: page
    width: 1600
    height: 900
    color: "#110b0d"
    property date now: new Date()
    property bool busy: false
    property string message: ""
    readonly property string family: "Inter"
    readonly property color ink: "#c1bdc0"
    readonly property color muted: "#a09a9e"
    readonly property color field: "#ed161417"
    readonly property color stroke: "#554045"
    readonly property int fieldWidth: Math.min(348, width - 44)

    function submit() {
        if (busy) return;
        const name = account.editText.trim();
        if (!name) {
            message = "Enter your username";
            accountField.forceActiveFocus();
            return;
        }
        if (session.currentIndex < 0) {
            message = "Choose a session";
            return;
        }
        busy = true;
        message = "";
        sddm.login(name, password.text, session.currentIndex);
        password.clear();
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            page.busy = false;
            page.message = "Sign-in failed. Try again.";
            password.clear();
            password.forceActiveFocus();
        }
        function onLoginSucceeded() { password.clear() }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: page.now = new Date()
    }
    Image {
        anchors.fill: parent
        source: "flowers.webp"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 2048
        cache: false
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#30090608" }
            GradientStop { position: 0.45; color: "#79090608" }
            GradientStop { position: 1; color: "#9a090608" }
        }
    }
    component Ink: Text {
        font.family: page.family
        font.pixelSize: 14
        font.weight: Font.Medium
        color: page.ink
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
    }
    component Icon: Canvas {
        property string symbol
        property color ink: page.muted
        width: 21
        height: 21
        onSymbolChanged: requestPaint()
        onInkChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.translate(width / 2, height / 2);
            c.lineWidth = 1.65;
            c.strokeStyle = ink;
            c.lineJoin = "round";
            c.lineCap = "round";
            c.beginPath();
            if (symbol === "lock") {
                c.roundedRect(-6.3, -1, 12.6, 9.7, 2, 2);
                c.moveTo(-4, -1);
                c.lineTo(-4, -4);
                c.arc(0, -4, 4, Math.PI, 2*Math.PI);
                c.lineTo(4, -1);
                c.moveTo(0, 3); c.lineTo(0, 5);
            } else if (symbol === "user") {
                c.arc(0, -4.5, 3.3, 0, 2*Math.PI);
                c.moveTo(-6.5,7); c.bezierCurveTo(-6.5,0,6.5,0,6.5,7);
            } else if (symbol === "down") {
                c.moveTo(-4,-2); c.lineTo(0,2); c.lineTo(4,-2);
            } else if (symbol === "enter") {
                c.moveTo(-6,0); c.lineTo(6,0);
                c.moveTo(1,-5); c.lineTo(6,0); c.lineTo(1,5);
            } else if (symbol === "power") {
                c.arc(0,1,7,-1.00,4.14);
                c.moveTo(0,-8); c.lineTo(0,0);
            } else if (symbol === "restart") {
                c.arc(0,1,7,-1.57,3.7);
                c.moveTo(3.5,-9); c.lineTo(0,-6); c.lineTo(3.5,-3);
            } else {
                for (let i of [-5,0,5]) { c.moveTo(i,0); c.lineTo(i,0.5); }
            }
            c.stroke();
        }
    }
    component Selector: ComboBox {
        id: choice
        height: 44
        font.family: page.family
        font.pixelSize: 14
        palette.text: page.ink
        palette.buttonText: page.ink
        palette.window: page.field
        palette.base: "#191719"
        palette.highlight: "#503036"
        palette.highlightedText: "#dedade"
        palette.button: "#191719"
        palette.windowText: page.ink
        background: Rectangle {
            color: page.field
            radius: 15
            border.width: 1
            border.color: choice.activeFocus ? page.stroke : "#27ffffff"
        }
        indicator: Icon {
            anchors.right: parent.right
            anchors.rightMargin: 13
            height: parent.height
            width: 22
            symbol: "down"
        }
    }
    Item {
        width: page.fieldWidth
        height: 324
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -12
        scale: Math.min(1, (page.height - 100) / height)
        Ink {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            font.pixelSize: 78
            font.letterSpacing: -4
            font.weight: Font.DemiBold
            color: "#c6c1c4"
            text: Qt.formatDateTime(page.now, "HH:mm")
        }
        Ink {
            y: 99
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 15
            text: Qt.locale("en_US").toString(page.now, "dddd, d MMMM")
        }
        Selector {
            id: account
            objectName: "account"
            y: 153
            anchors.horizontalCenter: parent.horizontalCenter
            height: 41
            width: Math.min(parent.width, Math.max(154, account.contentItem.implicitWidth + 88))
            background: Rectangle {
                radius: 15
                color: account.activeFocus || account.popup.visible ? page.field : "#95161417"
                border.color: account.activeFocus ? page.stroke : "#16ffffff"
            }
            editable: true
            enabled: !page.busy
            model: userModel
            textRole: "name"
            currentIndex: userModel.lastIndex >= 0 && userModel.lastIndex < count ? userModel.lastIndex : -1
            leftPadding: 40
            rightPadding: 43
            onActivated: {
                password.clear();
                page.message = "";
                password.forceActiveFocus();
            }
            onAccepted: password.forceActiveFocus()
            KeyNavigation.tab: password
            contentItem: TextField {
                id: accountField
                objectName: "accountField"
                text: account.editText
                horizontalAlignment: TextInput.AlignHCenter
                onTextEdited: { password.clear(); page.message = ""; }
                font: account.font
                color: page.ink
                placeholderText: "Username"
                placeholderTextColor: page.muted
                padding: 0
                verticalAlignment: TextInput.AlignVCenter
                background: null
                selectByMouse: true
            }
            Icon { x: 12; height: parent.height; symbol: "user" }
        }
        Rectangle {
            y: 207
            width: parent.width
            height: 56
            radius: 18
            color: page.field
            border.width: 1
            border.color: password.activeFocus ? "#775056" : "#29ffffff"
            Icon { x: 16; height: parent.height; symbol: "lock" }
            TextField {
                id: password
                objectName: "password"
                anchors.fill: parent
                anchors.leftMargin: 48
                anchors.rightMargin: 58
                padding: 0
                font.family: page.family
                font.pixelSize: 15
                placeholderText: "Password"
                placeholderTextColor: "#969194"
                color: page.ink
                echoMode: TextInput.Password
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                onTextEdited: page.message = ""
                enabled: !page.busy
                background: null
                verticalAlignment: TextInput.AlignVCenter
                onAccepted: page.submit()
                Keys.onEscapePressed: clear()
                KeyNavigation.tab: session
            }
            Rectangle {
                width: 37
                height: 37
                radius: 12
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: submitHit.containsMouse ? "#754048" : "#492e35"
                Icon {
                    anchors.centerIn: parent
                    symbol: page.busy ? "wait" : "enter"
                    ink: page.ink
                }
                MouseArea {
                    id: submitHit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.submit()
                }
            }
        }
        Ink {
            y: 282
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 13
            color: "#e6b9b9"
            text: page.message
        }
    }
    Selector {
        id: session
        objectName: "session"
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 24
        width: Math.min(230, page.width - 168)
        model: sessionModel
        currentIndex: sessionModel.lastIndex >= 0 && sessionModel.lastIndex < count ? sessionModel.lastIndex : (count ? 0 : -1)
        enabled: !page.busy
        textRole: "name"
        leftPadding: 16
        rightPadding: 40
        contentItem: Ink { text: session.displayText; elide: Text.ElideRight }
        KeyNavigation.tab: account
    }
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 10
        Repeater {
            model: 2
            Rectangle {
                id: button
                required property int index
                property bool armed: false
                visible: index === 0 ? sddm.canReboot : sddm.canPowerOff
                height: 44
                width: 44
                radius: 15
                color: armed ? "#67303a" : powerHit.containsMouse ? "#433137" : page.field
                enabled: !page.busy
                Icon { anchors.centerIn: parent; symbol: button.index === 0 ? "restart" : "power"; ink: page.ink }
                Timer { id: reset; interval: 3000; onTriggered: button.armed = false }
                MouseArea {
                    id: powerHit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (button.armed) {
                            if (button.index === 0) sddm.reboot();
                            else sddm.powerOff();
                        } else {
                            button.armed = true;
                            reset.restart();
                        }
                    }
                }
                ToolTip.visible: powerHit.containsMouse
                ToolTip.text: (armed ? "Confirm " : "") + (index === 0 ? "Restart" : "Shut down")
            }
        }
    }
    Component.onCompleted: {
        if (account.currentIndex < 0 && userModel.lastUser) account.editText = userModel.lastUser;
        if (account.editText.length) password.forceActiveFocus();
        else accountField.forceActiveFocus();
    }
}
