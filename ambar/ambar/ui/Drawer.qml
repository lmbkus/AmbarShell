pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: drawer
    property var p: ({
            bg: "#191615",
            panel: "#312823",
            line: "#514039",
            fg: "#ffedd5",
            soft: "#edcfaf",
            amber: "#ffb460",
            coral: "#ff7862"
        })
    property var stats: ({})
    property bool active: false
    property bool confirmClear: false
    Timer {
        id: clearTimeout
        interval: 3500
        onTriggered: drawer.confirmClear = false
    }
    property int speed: 360
    readonly property bool shown: active || progress > 0
    property real progress: 0
    readonly property bool inMotion: slide.running
    readonly property var items: (stats.notices || []).filter(n => mode === 0 || (mode === 1 ? n.live : !n.live))
    property int mode: 0
    property int startMode: 0
    property bool showBody: true
    signal close
    signal invoke(string name, string arg)
    clip: true
    enabled: active
    onActiveChanged: {
        confirmClear = false;
        if (active) {
            mode = startMode;
            forceActiveFocus();
        }
        slide.stop();
        const goal = active ? 1 : 0;
        const distance = Math.abs(goal - progress);
        if (speed === 0 || distance < 0.01) {
            progress = goal;
            return;
        }
        slide.from = progress;
        slide.to = goal;
        slide.duration = Math.round(speed * (active ? 0.86 : 0.65) * Math.sqrt(distance));
        slide.start();
    }
    Keys.onEscapePressed: {
        if (confirmClear) confirmClear = false;
        else close();
    }
    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Delete) {
            if (!e.isAutoRepeat && clearButton.enabled) clearButton.pressed();
            e.accepted = true;
        }
    }
    NumberAnimation {
        id: slide
        objectName: "drawerSlide"
        target: drawer
        property: "progress"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.24, 0.22, 0.29, 1, 1, 1]
    }
    component T: Text {
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.DemiBold
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: drawer.p.fg
        verticalAlignment: Text.AlignVCenter
    }
    component Button: Rectangle {
        id: b
        property string label
        property bool chosen: false
        signal pressed
        height: 31
        width: 92
        radius: 12
        color: chosen ? drawer.p.amber : hit.containsMouse ? drawer.p.line : drawer.p.panel
        T {
            anchors.centerIn: parent
            text: b.label
            color: b.chosen ? drawer.p.bg : drawer.p.fg
            font.pixelSize: 12
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: b.pressed()
        }
    }
    Rectangle {
        objectName: "drawerBody"
        x: Math.round((1 - drawer.progress) * drawer.width)
        width: drawer.width - 10
        height: drawer.height
        color: drawer.p.bg
        radius: 22
        T {
            x: 17
            y: 17
            font.pixelSize: 21
            font.bold: true
            text: "Notifications"
        }
        T {
            x: 17
            y: 47
            color: drawer.p.soft
            text: (drawer.stats.notices || []).filter(n => n.live).length + " active   ·   " + (drawer.stats.quiet ? "Quiet mode" : "Alerts on")
        }
        Button {
            x: 207
            y: 20
            width: 70
            label: drawer.stats.quiet ? "Resume" : "Quiet"
            chosen: !!drawer.stats.quiet
            onPressed: drawer.invoke("quiet", "")
        }
        Button {
            x: 283
            y: 20
            width: 31
            label: "×"
            onPressed: drawer.close()
        }
        Row {
            x: 14
            y: 79
            spacing: 5
            Repeater {
                model: ["All", "Active", "Recent"]
                Button {
                    required property int index
                    required property string modelData
                    width: 97
                    label: modelData
                    chosen: drawer.mode === index
                    onPressed: drawer.mode = index
                }
            }
        }
        ListView {
            id: messages
            x: 14
            y: 124
            width: parent.width - 28
            height: parent.height - 186
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: drawer.items
            delegate: Rectangle {
                id: note
                required property var modelData
                width: messages.width
                height: 74
                radius: 14
                color: area.containsMouse && modelData.actionable ? drawer.p.line : drawer.p.panel
                readonly property color tint: modelData.urgent ? drawer.p.coral : modelData.live ? drawer.p.amber : drawer.p.soft
                Rectangle {
                    x: 10
                    y: 13
                    radius: 11
                    width: 32
                    height: 32
                    color: Qt.alpha(note.tint, 0.14)
                    T {
                        anchors.centerIn: parent
                        text: note.modelData.app.slice(0, 1).toUpperCase()
                        color: note.tint
                        font.pixelSize: 16
                    }
                }
                T {
                    x: 52
                    y: 9
                    width: 205
                    color: note.tint
                    font.pixelSize: 11
                    text: note.modelData.app + (note.modelData.urgent ? "   ·   Urgent" : note.modelData.live ? "" : "   ·   Recent")
                }
                T {
                    x: 52
                    y: 26
                    width: 211
                    text: note.modelData.title
                    font.pixelSize: 13
                }
                T {
                    x: 52
                    y: 46
                    width: 232
                    text: drawer.showBody ? note.modelData.body : "Preview hidden"
                    font.weight: Font.Normal
                    color: drawer.p.soft
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.rightMargin: 38
                    hoverEnabled: true
                    enabled: note.modelData.live && note.modelData.actionable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        drawer.invoke("open-note", String(note.modelData.id));
                        drawer.close();
                    }
                }
                Button {
                    visible: note.modelData.live
                    x: parent.width - 35
                    y: 8
                    width: 27
                    height: 27
                    label: "×"
                    onPressed: drawer.invoke("dismiss-note", String(note.modelData.id))
                }
            }
            Column {
                anchors.centerIn: parent
                spacing: 10
                visible: !drawer.items.length
                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 29
                    text: "󰂚"
                    color: drawer.p.amber
                }
                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: 15
                    text: drawer.stats.noticeError ? "Mako is unavailable" : "All caught up"
                }
                T {
                    color: drawer.p.soft
                    text: "Your notifications will appear here."
                }
            }
        }
        Row {
            x: 14
            y: parent.height - 47
            spacing: 8
            Button {
                label: "Restore"
                width: 83
                onPressed: drawer.invoke("restore-note", "")
            }
            Button {
                label: "Dismiss"
                width: 90
                onPressed: drawer.invoke("dismiss-all", "")
            }
            Button {
                id: clearButton
                objectName: "clearInbox"
                label: drawer.confirmClear ? "Confirm" : "Clear all"
                width: 111
                chosen: drawer.confirmClear
                enabled: !drawer.stats.noticeError && (drawer.stats.notices || []).length > 0
                onEnabledChanged: if (!enabled) drawer.confirmClear = false
                opacity: enabled ? 1 : 0.5
                onPressed: {
                    if (drawer.confirmClear) {
                        drawer.invoke("clear-notices", "");
                        drawer.confirmClear = false;
                    } else {
                        drawer.confirmClear = true;
                        clearTimeout.restart();
                    }
                }
            }
        }
    }
}
