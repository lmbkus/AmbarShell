pragma ComponentBehavior: Bound
import "Motion.js" as Motion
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
        height: 316
        scale: Math.min(1, (root.width - 36) / width, (root.height - 32) / height)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Math.min(root.motion, 130) } }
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
                    Behavior on y { NumberAnimation { duration: Math.min(root.motion, 105); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    width: 134
                    height: 132
                    color: selected ? (root.confirm ? root.paletteData.coral : root.paletteData.amber) : Qt.alpha(root.paletteData.panel,0.96)
                    Behavior on color { ColorAnimation { duration: Math.min(root.motion, 90) } }
                    Emblem {
                        font.pixelSize: 38
                        y: 28
                        anchors.horizontalCenter: parent.horizontalCenter
                        symbol: ["lock-keyhole", "log-out", "rotate-ccw", "power"][tile.index]
                        color: tile.selected ? root.paletteData.bg : root.paletteData.amber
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
        Rectangle {
            visible: root.capturing
            anchors.horizontalCenter: parent.horizontalCenter
            y: 145
            width: 8
            height: 8
            radius: 4
            color: root.paletteData.coral
            Accessible.name: "Recording in progress"
            Accessible.role: Accessible.Indicator
        }
    }
}
