pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Item {
    id: root
    objectName: "activity"
    required property var p
    required property var bridge
    required property bool live
    property int speed: 280
    property int tab: 0
    property int previousTab: 0
    property real progress: 1
    property int direction: 1
    readonly property string status: pending ? (pending.ids ? "End " + pending.ids.length + " selected? Unsaved work may be lost." : (pending.enabled ? "Enable " : "Disable ") + pending.name + "?") :
        message || (fetching && !filtered.length ? "Loading…" : "")
    NumberAnimation {
        id: tabMotion
        target: root; property: "progress"; from: 0; to: 1
        duration: Math.round(root.speed*0.62)
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
    }
    property var tasks: []
    property var units: []
    property var selected: []
    property var pending: null
    property bool fetching: false
    property bool mounted: false
    property string message: ""
    readonly property int rowHeight: 32
    readonly property bool startup: tab === 2
    readonly property var filtered: (startup ? units : tasks).filter(r =>
        (tab !== 1 || (r.bg && r.can)) && (r.name + " " + (r.pid || "")).toLowerCase().includes(search.text.toLowerCase()))
    function refresh() {
        if (!mounted || !live || !bridge || fetching || pending || (list.moving && !startup)) return;
        fetching = true;
        bridge.request(tab === 2 ? "startup" : "processes");
    }
    function reset() {
        selected = [];
        pending = null;
        message = "";
        search.text = "";
        list.cancelFlick();
        list.positionViewAtBeginning();
        refresh();
    }
    onTabChanged: {
        direction = tab > previousTab ? 1 : -1;
        previousTab = tab;
        if (mounted) reset();
        if (speed) tabMotion.restart();
        else progress = 1;
    }
    onLiveChanged: {
        pending = null;
        if (live) refresh();
        else selected = [];
    }
    Component.onCompleted: { mounted = true; refresh(); }
    Connections {
        target: root.bridge || null
        function onResult(op, data) {
            if (!["startup","processes","end","toggle"].includes(op)) return;
            root.fetching = false;
            if (data.error || data.message) root.message = data.error || data.message;
            else if (root.message === "Window list unavailable" && !data.unavailable) root.message = "";
            if (op === "processes" && root.tab === 1 && data.unavailable) root.message = "Window list unavailable";
            if (op === "processes" && data.rows) {
                const offset = list.contentY - list.originY;
                root.tasks = data.rows;
                if (offset > 0) list.contentY = list.originY + Math.min(offset, Math.max(0, root.filtered.length*root.rowHeight - list.height));
                root.selected = root.selected.filter(id => data.rows.some(r => r.id === id && r.can));
            }
            if ((op === "startup" || op === "toggle") && data.rows) root.units = data.rows;
            const stale = root.tab === 2 ? op === "processes" : op === "startup" || op === "toggle";
            if (stale || op === "end") Qt.callLater(root.refresh);
        }
    }
    Timer {
        interval: 2000; repeat: true
        running: root.live && !root.startup && !root.pending
        onTriggered: root.refresh()
    }
    component Label: Text {
        font.family: "Inter"; font.pixelSize: 13; color: root.p.soft
        textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Label { text: "Activity"; font.pixelSize: 23; font.bold: true; color: root.p.fg }
    Label { y: 9; anchors.right: parent.right; text: root.filtered.length + (root.startup ? " entries" : " processes"); color: root.p.dim }
    Row {
        y: 43; spacing: 6
        Repeater {
            model: ["Running", "Background", "Startup"]
            DeskButton {
                required property int index
                required property string modelData
                objectName: "activityTab" + index
                p: root.p; width: 122; chosen: root.tab === index
                glyph: ["activity", "layers-3", "rocket"][index]
                label: modelData
                onHit: root.tab = index
            }
        }
    }
    Rectangle {
        y: 86; width: parent.width; height: 36; radius: 10; color: root.p.panel
        Emblem { x: 12; y: 10; symbol: "search"; font.pixelSize: 16; color: root.p.dim }
        Label { x: 38; y: 9; text: root.startup ? "Find a service or login app" : "Search by process name or PID"; visible: !search.text; color: root.p.dim }
        TextInput {
            id: search
            x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 50
            color: root.p.fg; selectByMouse: true; clip: true
            font.pixelSize: 14; onTextChanged: list.positionViewAtBeginning()
        }
    }
    Label { y: 136; x: 10; text: root.startup ? "ENTRY" : "NAME"; color: root.p.dim }
    Label { y: 136; x: 187; text: root.startup ? "" : "PID" }
    Label { y: 136; x: 244; text: root.startup ? "SCOPE" : "CPU %" }
    Label { y: 136; x: 312; text: root.startup ? "STATE" : "MiB" }
    ListView {
        id: list
        objectName: "processList"
        y: 158; width: parent.width; height: Math.floor((parent.height - (root.status ? 236 : 202))/root.rowHeight)*root.rowHeight; clip: true
        opacity: root.progress
        transform: Translate { x: 12*root.direction*(1-root.progress) }
        model: root.filtered
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: entry
            property string token: ""
            required property var modelData
            readonly property var r: modelData
            readonly property bool marked: root.selected.includes(r.id)
            width: list.width; height: root.rowHeight; radius: 8
            color: marked ? root.p.line : mouse.containsMouse ? root.p.panel : "transparent"
            Label {
                x: 10; y: 8; width: root.startup ? 228 : 172
                text: entry.r.name; color: entry.r.can ? root.p.fg : root.p.dim
            }
            Label { x: 187; y: 8; width: 54; text: entry.r.pid || "" }
            Label { x: 244; y: 8; width: 66; text: entry.r.kind || Number(entry.r.cpu).toFixed(1); color: root.p.peach }
            Label { x: 312; y: 8; width: 48; text: entry.r.kind ? (entry.r.enabled ? "On" : "Off") : Math.round(entry.r.ram) }
            Rectangle {
                x: 360; y: 10; width: 14; height: 14; radius: 5
                visible: !!entry.r.can
                readonly property bool checked: entry.r.kind ? !!entry.r.enabled : entry.marked
                color: checked ? root.p.amber : "transparent"
                border.color: checked ? root.p.amber : root.p.dim
                Label { anchors.centerIn: parent; text: parent.checked ? "✓" : ""; color: root.p.bg; font.pixelSize: 11 }
            }
            Label { x: 362; y: 8; visible: !entry.r.can; text: "–"; color: root.p.dim }
            MouseArea {
                id: mouse
                anchors.fill: parent; hoverEnabled: true
                enabled: entry.r.can && !root.pending && !(root.startup && root.fetching)
                cursorShape: Qt.PointingHandCursor
                onPressed: entry.token = entry.r.id
                onClicked: {
                    const row = entry.r;
                    if (row.id !== entry.token) return;
                    root.message = "";
                    if (row.kind) root.pending = {id:row.id, enabled:!row.enabled, name:row.name};
                    else if (entry.marked) root.selected = root.selected.filter(id => id !== row.id);
                    else if (root.selected.length < 32) root.selected = root.selected.concat([row.id]);
                }
            }
        }
    }
    Label {
        objectName: "processStatus"
        y: parent.height - 66; width: parent.width
        visible: !!root.status
        color: root.pending ? root.p.coral : root.p.dim
        text: root.status
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        DeskButton {
            p: root.p; width: 110
            label: root.pending ? "Cancel" : root.startup ? "Refresh" : "Deselect"
            onHit: {
                if (root.pending) root.pending = null;
                else if (root.startup) root.refresh();
                else root.selected = [];
            }
        }
        DeskButton {
            p: root.p; width: 150
            visible: !root.startup || !!root.pending
            chosen: true; alert: !!root.pending
            enabled: !!root.pending || root.selected.length > 0
            label: root.pending ? "Confirm" : "End selected  ·  " + root.selected.length
            onHit: {
                if (!root.pending) { root.pending = {ids:root.selected.slice()}; return; }
                root.fetching = true;
                root.bridge.request(root.pending.ids ? "end" : "toggle", root.pending);
                root.pending = null;
                root.selected = [];
            }
        }
    }
}
