pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root
    required property var paletteData
    property string backdrop
    property int choice: 0
    property bool confirm: false
    property bool capturing: false
    property int motion: 200
    property date now: new Date()
    property bool hour12: false
    onConfirmChanged: {
        if (confirm) disarm.restart();
        else disarm.stop();
    }
    Timer { id: disarm; interval: 6000; onTriggered: root.confirm = false }
    readonly property var entries: [["Lock", "lock"], ["Log out", "logout"], ["Restart", "reboot"], ["Shut down", "poweroff"]]
    signal cancel
    signal execute(string action)
    function choose(i) {
        if (i !== choice) confirm = false;
        choice = i;
    }
    function activate() {
        if (choice === 0 || confirm)
            execute(entries[choice][1]);
        else
            confirm = true;
    }
    focus: true
    Keys.onPressed: e => {
        if (e.isAutoRepeat) return;
        if (e.key === Qt.Key_Escape) {
            if (confirm) confirm = false;
            else cancel();
        } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) choose((choice + 3) % 4);
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) choose((choice + 1) % 4);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) activate();
        else return;
        e.accepted = true;
    }
    Component.onCompleted: forceActiveFocus()
    Image {
        anchors.fill: parent
        source: root.backdrop
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 1440
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(root.paletteData.bg, 0.54) }
            GradientStop { position: 0.5; color: Qt.alpha(root.paletteData.bg, 0.81) }
            GradientStop { position: 1.0; color: Qt.alpha(root.paletteData.bg, 0.93) }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.cancel()
        }
    }
    component Caption: Text {
        font.family: "Inter"
        color: root.paletteData.fg
        font.pixelSize: 14
        font.weight: Font.Medium
        anchors.horizontalCenter: parent.horizontalCenter
    }
    Item {
        id: body
        anchors.centerIn: parent
        width: 644
        height: 406
        scale: Math.min(1, (root.width - 36) / width, (root.height - 32) / height)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: root.motion ? 165 : 0 } }
        Caption {
            text: Qt.locale("en_US").toString(root.now, root.hour12 ? "h:mm AP" : "HH:mm")
            font.pixelSize: 84
            font.letterSpacing: -4
            font.weight: Font.DemiBold
        }
        Caption {
            y: 107
            text: Qt.locale("en_US").toString(root.now, "dddd, d MMMM")
            font.pixelSize: 17
            color: root.paletteData.soft
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 180
            spacing: 18
            Repeater {
                model: root.entries
                Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    objectName: "session" + index
                    readonly property bool selected: root.choice === index
                    radius: 27
                    y: selected ? -5 : 0
                    border.width: 1
                    border.color: Qt.alpha(root.paletteData.fg, selected ? 0.3 : 0.09)
                    Behavior on y { NumberAnimation { duration: root.motion ? 130 : 0; easing.type: Easing.OutCubic } }
                    width: 134
                    height: 132
                    color: selected ? (root.confirm ? root.paletteData.coral : root.paletteData.amber) : Qt.alpha(root.paletteData.panel,0.96)
                    Behavior on color { ColorAnimation { duration: root.motion ? 110 : 0 } }
                    Canvas {
                        width: 44
                        height: 44
                        y: 24
                        anchors.horizontalCenter: parent.horizontalCenter
                        property color ink: tile.selected ? root.paletteData.bg : root.paletteData.amber
                        onInkChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d");
                            c.reset(); c.translate(22,22);
                            c.lineWidth = 2.6;
                            c.lineCap = "round"; c.lineJoin = "round";
                            c.strokeStyle = ink; c.beginPath();
                            if (tile.index === 0) {
                                c.roundedRect(-12,-3,24,18,4,4);
                                c.moveTo(-7,-3); c.lineTo(-7,-8);
                                c.arc(0,-8,7,Math.PI,2*Math.PI); c.lineTo(7,-3);
                                c.moveTo(0,4); c.lineTo(0,8);
                            } else if (tile.index === 1) {
                                c.moveTo(1,-8); c.lineTo(1,-11); c.quadraticCurveTo(1,-14,-2,-14);
                                c.lineTo(-11,-14); c.quadraticCurveTo(-14,-14,-14,-11);
                                c.lineTo(-14,11); c.quadraticCurveTo(-14,14,-11,14); c.lineTo(-2,14);
                                c.quadraticCurveTo(1,14,1,11); c.lineTo(1,8);
                                c.moveTo(-5,0); c.lineTo(15,0);
                                c.moveTo(9,-6); c.lineTo(15,0); c.lineTo(9,6);
                            } else if (tile.index === 2) {
                                c.arc(0,1,13,-1.57,3.83);
                                c.moveTo(5,-17); c.lineTo(0,-12); c.lineTo(5,-7);
                            } else {
                                c.arc(0,1,13,-1.02,4.16);
                                c.moveTo(0,-15); c.lineTo(0,0);
                            }
                            c.stroke();
                        }
                    }
                    Caption {
                        y: 87
                        text: tile.selected && root.confirm ? "Confirm" : tile.modelData[0]
                        font.weight: Font.DemiBold
                        color: tile.selected ? root.paletteData.bg : root.paletteData.fg
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: if (containsMouse && !root.confirm) root.choose(tile.index)
                        onClicked: {
                            root.choose(tile.index);
                            root.activate();
                        }
                    }
                }
            }
        }
        Row {
            y: 349
            visible: !root.confirm
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 24
            Repeater {
                model: [["←  →","Choose"], ["Enter","Select"], ["Esc","Cancel"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 8
                    Rectangle {
                        width: keyText.implicitWidth + 16
                        height: 26
                        radius: 8
                        color: Qt.alpha(root.paletteData.fg,0.1)
                        Text {
                            id: keyText
                            anchors.centerIn: parent
                            color: root.paletteData.fg
                            font.family: "Inter"
                            font.pixelSize: 12
                            text: hint.modelData[0]
                        }
                    }
                    Text {
                        height: 26
                        verticalAlignment: Text.AlignVCenter
                        color: root.paletteData.soft
                        font.family: "Inter"
                        font.pixelSize: 13
                        text: hint.modelData[1]
                    }
                }
            }
        }
        Caption {
            y: 351
            visible: root.confirm
            color: root.paletteData.soft
            text: root.entries[root.choice][0] + "?  Save your work first.  ·  Esc to go back"
        }
        Caption {
            y: 389
            visible: root.capturing
            text: "Recording in progress. Stop and save before leaving."
            color: root.paletteData.coral
        }
    }
}
