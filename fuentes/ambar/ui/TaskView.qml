pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick
import QtQuick.Controls.Basic as Controls

Item {
    id: root
    objectName: "activity"
    required property var p
    required property var bridge
    required property bool live
    signal dismiss()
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
    readonly property real pidColumn: width * 0.46
    readonly property real cpuColumn: width * 0.62
    readonly property real memoryColumn: width * 0.79
    readonly property real checkColumn: width - 24
    readonly property bool startup: tab === 2
    function selectable(row) { return row.can && (tab !== 1 || row.bg); }
    readonly property var filtered: (startup ? units : tasks).filter(r =>
        (tab !== 1 || selectable(r)) && (r.name + " " + (r.pid || "")).toLowerCase().includes(search.text.toLowerCase()))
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
                root.selected = root.selected.filter(id => data.rows.some(r => r.id === id && root.selectable(r)));
                if (root.pending?.ids && root.pending.ids.some(id => !root.selected.includes(id)))
                    root.pending = null;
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
        font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Normal; color: root.p.soft
        textFormat: Text.PlainText; elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component ColumnTitle: Label {
        height: parent.height
        font.pixelSize: 10
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
        color: root.p.dim
    }
    AmbarPanelHeader {
        id: heading
        width: parent.width
        p: root.p
        motion: root.speed
        title: qsTr("Activity")
        glyph: "activity"
        detail: root.startup
            ? (root.filtered.length === 1 ? qsTr("1 startup entry") : qsTr("%1 startup entries").arg(root.filtered.length))
            : (root.filtered.length === 1 ? qsTr("1 process") : qsTr("%1 processes").arg(root.filtered.length))
        onDismiss: root.dismiss()
    }
    AmbarPanelTabs {
        id: tabs
        anchors.top: heading.bottom
        anchors.topMargin: 10
        width: parent.width
        p: root.p
        motion: root.speed
        labels: [qsTr("Running"), qsTr("Background"), qsTr("Startup")]
        glyphs: ["activity", "layers-3", "rocket"]
        buttonPrefix: "activityTab"
        currentIndex: root.tab
        onActivated: index => root.tab = index
    }
    Rectangle {
        id: searchField
        anchors.top: tabs.bottom
        anchors.topMargin: 9
        width: parent.width; height: 36; radius: 11
        color: root.p.control
        border.color: search.activeFocus ? root.p.focus : root.p.line
        Emblem { x: 11; anchors.verticalCenter: parent.verticalCenter; symbol: "search"; font.pixelSize: 17; color: root.p.dim }
        Label {
            x: 35; height: parent.height
            width: parent.width - x - 10
            text: root.startup ? qsTr("Find a service or login app") : qsTr("Search by name or PID")
            visible: !search.text && !search.preeditText
            color: root.p.dim
        }
        TextInput {
            id: search
            objectName: "activitySearch"
            x: 35; height: parent.height; width: parent.width - x - 10
            verticalAlignment: TextInput.AlignVCenter
            color: root.p.fg; selectByMouse: true; clip: true
            selectionColor: root.p.amber
            selectedTextColor: root.p.ink
            font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Normal
            activeFocusOnTab: true
            Accessible.name: qsTr("Search activity")
            onTextChanged: list.positionViewAtBeginning()
        }
    }
    Rectangle {
        id: table
        anchors.top: searchField.bottom
        anchors.topMargin: 10
        anchors.bottom: feedback.visible ? feedback.top : actions.top
        anchors.bottomMargin: 10
        width: parent.width
        radius: 15
        color: root.p.panel
        border.color: Qt.alpha(root.p.line, 0.62)
        Rectangle {
            id: columnBar
            x: 1; y: 1; width: parent.width - 2; height: 28
            topLeftRadius: 13; topRightRadius: 13
            color: root.p.control
            ColumnTitle { x: 11; text: root.startup ? qsTr("ENTRY") : qsTr("NAME") }
            ColumnTitle { x: root.pidColumn; visible: !root.startup; text: "PID" }
            ColumnTitle { x: root.cpuColumn; text: root.startup ? qsTr("SCOPE") : "CPU %" }
            ColumnTitle { x: root.memoryColumn; text: root.startup ? qsTr("STATE") : "MiB" }
        }
        ListView {
            id: list
            objectName: "processList"
            anchors { top: columnBar.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
            anchors.bottomMargin: 5
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            clip: true
            opacity: root.progress
            model: root.filtered
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollIndicator.vertical: Controls.ScrollIndicator {
                padding: 0
                contentItem: Rectangle { implicitWidth: 2; radius: 1; color: root.p.dim }
            }
            delegate: Rectangle {
                id: entry
                property string token: ""
                required property int index
                required property var modelData
                readonly property var r: modelData
                readonly property bool marked: root.selected.includes(r.id)
                width: list.width; height: root.rowHeight; radius: 8
                color: marked ? root.p.selected : mouse.containsMouse ? root.p.hover
                    : index % 2 ? Qt.alpha(root.p.deep, 0.28) : "transparent"
                transform: Translate { x: 8 * root.direction * (1 - root.progress) }
                Label {
                    x: 8; height: parent.height
                    width: (root.startup ? root.cpuColumn : root.pidColumn) - x - 12
                    text: entry.r.name; color: entry.r.can ? root.p.fg : root.p.dim
                }
                Label {
                    x: root.pidColumn - 3; height: parent.height; width: root.cpuColumn - root.pidColumn - 6
                    text: entry.r.pid || ""; color: root.p.dim; font.features: ({"tnum": 1})
                }
                Label {
                    x: root.cpuColumn - 3; height: parent.height; width: root.memoryColumn - root.cpuColumn - 6
                    text: entry.r.kind || Number(entry.r.cpu).toFixed(1)
                    color: entry.marked ? root.p.focus : root.p.soft
                    font.features: ({"tnum": 1})
                }
                Label {
                    x: root.memoryColumn - 3; height: parent.height; width: root.checkColumn - root.memoryColumn - 3
                    text: entry.r.kind ? (entry.r.enabled ? qsTr("On") : qsTr("Off")) : Math.round(entry.r.ram)
                    color: entry.r.kind && entry.r.enabled ? root.p.focus : root.p.dim
                    font.features: ({"tnum": 1})
                }
                Rectangle {
                    x: root.checkColumn - 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14; radius: 5
                    visible: !!entry.r.can
                    readonly property bool checked: entry.r.kind ? !!entry.r.enabled : entry.marked
                    color: checked ? root.p.selected : "transparent"
                    border.color: checked ? root.p.focus : root.p.line
                    Emblem {
                        anchors.centerIn: parent
                        visible: parent.checked
                        symbol: "check"; color: root.p.focus; font.pixelSize: 12
                    }
                }
                Label {
                    x: root.checkColumn - 1; height: parent.height
                    visible: !entry.r.can; text: "–"; color: root.p.dim
                }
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
            anchors.centerIn: list
            visible: !list.count && !root.status
            text: qsTr("No matching entries")
            color: root.p.dim
        }
    }
    Rectangle {
        id: feedback
        anchors.bottom: actions.top
        anchors.bottomMargin: 8
        width: parent.width; height: statusLabel.implicitHeight + 14; radius: 10
        visible: !!root.status
        color: root.pending ? Qt.tint(root.p.panel, Qt.alpha(root.p.coral, 0.11)) : root.p.panel
        Label {
            id: statusLabel
            objectName: "processStatus"
            anchors.fill: parent
            anchors.margins: 7
            color: root.pending ? root.p.coral : root.p.dim
            text: root.status
            wrapMode: Text.WordWrap
        }
    }
    Row {
        id: actions
        anchors.bottom: parent.bottom; anchors.right: parent.right; spacing: 8
        DeskButton {
            p: root.p; width: 110; height: 36
            motion: root.speed
            label: root.pending ? "Cancel" : root.startup ? "Refresh" : "Deselect"
            onHit: {
                if (root.pending) root.pending = null;
                else if (root.startup) root.refresh();
                else root.selected = [];
            }
        }
        DeskButton {
            p: root.p; width: 150; height: 36
            motion: root.speed
            visible: !root.startup || !!root.pending
            chosen: true; alert: !!root.pending
            enabled: !!root.pending || root.selected.length > 0
            label: root.pending ? "Confirm" : "End selected  ·  " + root.selected.length
            onHit: {
                if (!root.pending) { root.pending = {ids:root.selected.slice(), background: root.tab === 1}; return; }
                root.fetching = true;
                root.bridge.request(root.pending.ids ? "end" : "toggle", root.pending);
                root.pending = null;
                root.selected = [];
            }
        }
    }
}
