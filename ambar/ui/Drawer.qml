pragma ComponentBehavior: Bound
import "Motion.js" as Motion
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
    property var omitted: []
    readonly property var items: {
        const rows = stats.notices || [];
        if (!omitted.length && !hiddenHistory.length) return rows;
        const hidden = new Set(hiddenHistory);
        const removed = new Set(omitted);
        return rows.filter(n => !removed.has(n.id) && (n.live || !hidden.has(n.id)));
    }
    property var hiddenHistory: []
    function dismiss(n) {
        if (n.live) {
            omitted = omitted.concat([n.id]);
            invoke("dismiss-note", String(n.id));
        } else hiddenHistory = hiddenHistory.concat([n.id]).slice(-64);
    }
    function clearNow() {
        if (!clearButton.enabled) return;
        omitted = (stats.notices || []).map(n => n.id);
        hiddenHistory = [];
        invoke("clear-notices", "");
    }
    Timer { id: retry; interval: 4500; onTriggered: drawer.omitted = [] }
    onOmittedChanged: if (omitted.length) retry.restart()
    property int speed: 360
    property string effect: "slide"
    onSpeedChanged: if (!speed) { slide.stop(); progress = active ? 1 : 0; }
    readonly property bool shown: active || progress > 0
    property real progress: 0
    readonly property bool inMotion: slide.running
    property color titleColor: p.amber
    property bool showBody: true
    signal close
    signal invoke(string name, string arg)
    clip: true
    enabled: active
    onActiveChanged: {
        if (active) {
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
    Keys.onEscapePressed: close()
    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Delete) {
            if (!e.isAutoRepeat && clearButton.enabled) drawer.clearNow();
            e.accepted = true;
        }
    }
    NumberAnimation {
        id: slide
        objectName: "drawerSlide"
        target: drawer
        property: "progress"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curve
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
    component Cross: Rectangle {
        id: cross
        signal pressed()
        property string description: "Close"
        width: 30
        height: 30
        radius: 15
        color: crossHit.containsMouse ? drawer.p.line : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: description
        Accessible.onPressAction: pressed()
        Emblem {
            anchors.centerIn: parent
            symbol: "x"
            font.pixelSize: 17
            color: crossHit.containsMouse ? drawer.p.fg : drawer.p.soft
        }
        MouseArea {
            id: crossHit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cross.pressed()
        }
    }
    Rectangle {
        id: body
        objectName: "drawerBody"
        x: (1 - drawer.progress) * drawer.width * (drawer.effect === "slide" ? 1 : drawer.effect === "glide" ? 0.18 : 0)
        y: drawer.effect === "rise" ? (1-drawer.progress)*20 : 0
        opacity: drawer.effect === "slide" ? 1 : drawer.progress
        width: drawer.width - 10
        height: drawer.height
        color: drawer.p.bg
        radius: 22
        T {
            x: 19; height: 57
            font.pixelSize: 19
            font.bold: true
            text: "Notifications"
        }
        Cross {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 14
            onPressed: drawer.close()
        }
        ListView {
            id: messages
            objectName: "notificationList"
            x: 12; y: 57
            width: parent.width - 24
            height: Math.max(0, parent.height - 120)
            clip: true
            spacing: 6
            cacheBuffer: 80
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            model: ListModel { id: feed }
            function fields(n) {
                return {uid: String(n.id), application: n.app || "Desktop", summary: n.title || "",
                    message: n.body || "", live: !!n.live, urgent: !!n.urgent, actionable: !!n.actionable};
            }
            function sync() {
                const rows = drawer.items;
                if (!rows.length) {
                    if (feed.count) feed.clear();
                    return;
                }
                let start = 0;
                while (start < rows.length && start < feed.count && feed.get(start).uid === String(rows[start].id))
                    ++start;
                let oldEnd = feed.count, end = rows.length;
                while (oldEnd > start && end > start && feed.get(oldEnd-1).uid === String(rows[end-1].id)) {
                    --oldEnd;
                    --end;
                }
                if (oldEnd > start) feed.remove(start,oldEnd-start);
                for (let i = 0; i < rows.length; ++i) {
                    const n = rows[i];
                    if (i >= start && i < end) {
                        feed.insert(i,fields(n));
                        continue;
                    }
                    const old = feed.get(i);
                    if (old.application !== n.app || old.summary !== n.title || old.message !== n.body ||
                            old.live !== !!n.live || old.urgent !== !!n.urgent || old.actionable !== !!n.actionable)
                        feed.set(i,fields(n));
                }
                if (!start && end > 0 && messages.atYBeginning) messages.positionViewAtBeginning();
            }
            Connections { target: drawer; function onItemsChanged() { messages.sync(); } }
            Component.onCompleted: sync()
            displaced: Transition {
                enabled: drawer.speed > 0 && drawer.active && !drawer.inMotion
                NumberAnimation { property: "y"; duration: Math.min(drawer.speed,145); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
            }
            delegate: Rectangle {
                id: note
                required property var model
                width: messages.width
                height: 74
                radius: 14
                color: area.containsMouse && model.actionable ? drawer.p.line : drawer.p.panel
                readonly property color tint: model.urgent ? drawer.p.coral : model.live ? drawer.titleColor : drawer.p.soft
                Rectangle {
                    x: 11; y: 12
                    radius: 11
                    width: 32; height: 32
                    color: Qt.alpha(note.tint, 0.13)
                    T {
                        anchors.centerIn: parent
                        text: note.model.application.slice(0, 1).toUpperCase()
                        color: note.tint
                        font.pixelSize: 16
                    }
                }
                T {
                    x: 53; y: 9; width: parent.width - 92
                    color: note.tint
                    font.pixelSize: 11
                    text: note.model.application
                }
                T {
                    x: 53; y: 26; width: parent.width - 92
                    text: note.model.summary
                    font.pixelSize: 13
                }
                T {
                    x: 53; y: 46; width: parent.width - 66
                    text: drawer.showBody ? note.model.message : "Preview hidden"
                    font.weight: Font.Normal
                    color: drawer.p.soft
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.rightMargin: 37
                    hoverEnabled: true
                    enabled: note.model.live && note.model.actionable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        drawer.invoke("open-note", note.model.uid);
                        drawer.close();
                    }
                }
                Cross {
                    objectName: "removeAlert"+note.model.uid
                    x: parent.width - 35; y: 5
                    description: "Remove notification"
                    onPressed: drawer.dismiss({id: Number(note.model.uid),live: note.model.live})
                }
            }
        }
        T {
            anchors.centerIn: parent
            visible: feed.count === 0 && (!!drawer.stats.notices || !!drawer.stats.noticeError)
            color: drawer.p.soft
            font.weight: Font.Normal
            font.pixelSize: 14
            text: drawer.stats.noticeError ? "Mako is unavailable" : "No notifications"
        }
        Rectangle {
            id: clearButton
            objectName: "clearInbox"
            width: 42; height: 42; radius: 21
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 11
            enabled: !drawer.stats.noticeError && feed.count > 0
            opacity: enabled ? 1 : 0.38
            readonly property color ink: binHit.containsMouse ? drawer.p.coral : drawer.p.soft
            color: binHit.containsMouse ? Qt.alpha(drawer.p.coral,0.14) : drawer.p.panel
            scale: binHit.pressed && drawer.speed ? 0.91 : 1
            Accessible.role: Accessible.Button
            Accessible.name: "Clear notifications"
            Accessible.onPressAction: drawer.clearNow()
            Behavior on scale { NumberAnimation { duration: Math.min(drawer.speed,90); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
            Behavior on color { ColorAnimation { duration: Math.min(drawer.speed,100) } }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 16; width: 14; height: 15; radius: 2.5
                color: "transparent"
                border.width: 1.6; border.color: clearButton.ink
                Rectangle { x: 4; y: 3.5; width: 1.5; height: 7; radius: 1; color: clearButton.ink }
                Rectangle { x: 8.5; y: 3.5; width: 1.5; height: 7; radius: 1; color: clearButton.ink }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 14; width: 19; height: 1.8; radius: 1
                color: clearButton.ink
                rotation: binHit.containsMouse && drawer.speed ? -12 : 0
                transformOrigin: Item.Left
                Behavior on rotation { NumberAnimation { duration: Math.min(drawer.speed,125); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -3; width: 8; height: 5; radius: 2
                    color: "transparent"
                    border.width: 1.6; border.color: clearButton.ink
                }
            }
            MouseArea {
                id: binHit
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: drawer.clearNow()
            }
        }
    }
}
