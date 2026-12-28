pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Item {
    id: cal
    required property var p
    required property var bridge
    property bool compact: false
    property bool compactNotes: false
    property bool animateOnShow: true
    readonly property int compactNoteHeight: height < 285 ? 56 : 91
    readonly property real cellWidth: compact ? width / 7 : 49
    readonly property real cellHeight: compact ? Math.max(14, Math.min(31,
        (height - 39 - 24 - (compactNotes ? compactNoteHeight + 5 : 0)) / 6)) : 31
    property int speed: 360
    property string effect: "cascade"
    readonly property bool animated: speed > 0 && effect !== "off"
    property real monthProgress: 1
    property real noteProgress: 1
    property int direction: 1
    function enterMonth(dir) {
        direction = dir;
        if (animated && visible) monthArrival.restart();
    }
    function progress(index) {
        const row = Math.floor(index/7);
        const col = direction > 0 ? index % 7 : 6 - index % 7;
        const delay = effect === "cascade" ? row * 0.075 : effect === "wave" ? (row + col) * 0.035 : 0;
        const t = Math.max(0, Math.min(1, (monthProgress-delay)/(1-delay)));
        return 1 - (1-t)*(1-t)*(1-t);
    }
    function finishMotion() {
        monthArrival.stop();
        noteArrival.stop();
        monthProgress = 1;
        noteProgress = 1;
    }
    onAnimatedChanged: if (!animated) finishMotion()
    NumberAnimation {
        id: monthArrival
        target: cal; property: "monthProgress"
        from: 0; to: 1; duration: cal.speed
    }
    NumberAnimation {
        id: noteArrival
        target: cal; property: "noteProgress"
        from: 0; to: 1; duration: Math.round(cal.speed * 0.7)
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
    }
    property date focusDate: new Date()
    readonly property int offset: (new Date(focusDate.getFullYear(),focusDate.getMonth(),1).getDay()+6)%7
    readonly property int count: new Date(focusDate.getFullYear(),focusDate.getMonth()+1,0).getDate()
    property var marked: []
    property string status: ""
    property bool loading: false
    property bool dirty: false
    property string key: Qt.formatDate(focusDate,"yyyy-MM-dd")
    property int sequence: 0
    property int latest: 0
    property var drafts: ({})
    function save() {
        saveTimer.stop();
        if (!bridge || loading || !dirty) return;
        dirty = false;
        const token = ++sequence;
        drafts[key] = {token: token, text: memo.text};
        latest = token;
        status = "Saving…";
        bridge.request("day",{date:key,note:memo.text,token:token});
    }
    function select(day) {
        save();
        const delta = 12*(day.getFullYear()-focusDate.getFullYear())+day.getMonth()-focusDate.getMonth();
        const changed = delta || day.getDate() !== focusDate.getDate();
        loading = true;
        focusDate = day;
        if (delta) {
            marked = [];
            enterMonth(delta < 0 ? -1 : 1);
        }
        if (changed && animated && visible) noteArrival.restart();
        notes.contentY = 0;
        memo.text = drafts[key]?.text ?? "";
        status = "";
        if (bridge) {
            latest = ++sequence;
            bridge.request("day",{date:key,token:latest});
        } else loading = false;
    }
    function shift(n) { select(new Date(focusDate.getFullYear(),focusDate.getMonth()+n,1)); }
    onVisibleChanged: {
        if (visible) {
            select(focusDate);
            if (animateOnShow) enterMonth(1);
        } else {
            finishMotion();
            save();
        }
    }
    Component.onCompleted: if (visible && !loading) select(focusDate)
    Timer { id: saveTimer; interval: 450; onTriggered: cal.save() }
    Connections {
        target: cal.bridge || null
        function onResult(op,d) {
            if (op !== "day") return;
            if (d.saved && !d.error && cal.drafts[d.date]?.token === d.token)
                delete cal.drafts[d.date];
            if (d.date !== cal.key || d.token !== cal.latest) return;
            if (d.error) {
                cal.status = d.error;
                cal.loading = false;
                cal.dirty = cal.dirty || !!cal.drafts[cal.key];
                return;
            }
            if (cal.loading && !d.saved) {
                memo.text = cal.drafts[cal.key]?.text ?? d.note;
                cal.loading = false;
                cal.dirty = !!cal.drafts[cal.key];
            }
            cal.marked = d.days;
            cal.status = d.saved && !cal.dirty ? "Saved" : "";
        }
    }
    component L: Text { color: cal.p.fg; font.family: "Inter"; font.pixelSize: cal.compact && cal.height < 285 ? 13 : 15; font.weight: Font.Medium }
    L { opacity: cal.progress(0); x: cal.effect === "slide" ? 14*cal.direction*(1-cal.progress(0)) : 0; text: Qt.locale().toString(cal.focusDate,"MMMM yyyy"); width: Math.max(60, monthActions.x - 8); elide: Text.ElideRight
        font.weight: Font.DemiBold; font.pixelSize: cal.compact ? 16 : 19; y: 5 }
    Row {
        id: monthActions
        x: cal.compact ? cal.width - width : 184
        spacing: 5
        DeskButton { motion: cal.speed; objectName: "previousMonth"; glyph: "chevron-left"; Accessible.name: "Previous month"; p: cal.p; onHit: cal.shift(-1) }
        DeskButton { motion: cal.speed; objectName: "today"; label: "Today"; p: cal.p; onHit: cal.select(new Date()) }
        DeskButton { motion: cal.speed; objectName: "nextMonth"; glyph: "chevron-right"; Accessible.name: "Next month"; p: cal.p; onHit: cal.shift(1) }
    }
    Grid {
        y: 39; columns: 7
        Repeater {
            model: ["Mo","Tu","We","Th","Fr","Sa","Su"]
            L {
                required property string modelData
                width: cal.cellWidth; height: 24; horizontalAlignment: Text.AlignHCenter; text: modelData; color: cal.p.dim
            }
        }
        Repeater {
            model: 42
            Item {
                id: cell
                required property int index
                width: cal.cellWidth; height: cal.cellHeight
                property int day: index - cal.offset + 1
                property bool chosen: day === cal.focusDate.getDate()
                objectName: "day" + day
                readonly property real arrival: cal.progress(index)
                opacity: 0.08 + 0.92*arrival
                Rectangle {
                    anchors.centerIn: parent; width: Math.min(42, parent.width - 2); height: parent.height - 2; radius: height / 2
                    transform: Translate {
                        x: cal.effect === "slide" ? 18*cal.direction*(1-cell.arrival) : 0
                        y: cal.effect === "cascade" ? 7*(1-cell.arrival) : cal.effect === "wave" ? 11*(1-cell.arrival)*cal.direction : 0
                    }
                    scale: !cal.animated ? 1 : over.pressed ? 0.88 : cell.chosen ? 1.045 : over.containsMouse ? 1.025 : 1
                    Behavior on scale { NumberAnimation { duration: cal.animated ? Math.round(cal.speed*0.47) : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    Behavior on color { ColorAnimation { duration: cal.animated ? Math.min(130,cal.speed) : 0 } }
                    visible: cell.day > 0 && cell.day <= cal.count
                    color: cell.chosen ? cal.p.amber : over.containsMouse ? cal.p.line : "transparent"
                    L { anchors.centerIn: parent; text: cell.day; color: cell.chosen ? (cal.p.ink || cal.p.bg) : cal.p.fg }
                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: 4
                        y: 4; width: 3; height: 3; radius: 1.5
                        color: cell.chosen ? cal.p.bg : cal.p.amber
                        visible: cal.marked.includes(cal.key.slice(0,8) + String(cell.day).padStart(2,"0"))
                    }
                    MouseArea {
                        id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: cal.select(new Date(cal.focusDate.getFullYear(),cal.focusDate.getMonth(),cell.day))
                    }
                }
            }
        }
    }
    Rectangle {
        visible: !cal.compact || cal.compactNotes
        opacity: 0.28+0.72*cal.noteProgress
        y: (cal.compact ? cal.height - cal.compactNoteHeight : 0) + (cal.effect === "cascade" ? (1-cal.noteProgress)*9 : 0)
        x: (cal.compact ? 0 : 360) + (cal.effect === "slide" ? 10*cal.direction*(1-cal.noteProgress) : 0)
        width: cal.compact ? cal.width : 244
        height: cal.compact ? cal.compactNoteHeight : 248
        radius: cal.compact ? 12 : 20
        color: cal.compact ? cal.p.deep || cal.p.bg : cal.p.panel
        L { x: 16; y: cal.compact ? 5 : 16; text: Qt.locale().toString(cal.focusDate,"dddd, MMM d"); color: cal.p.peach; font.weight: Font.DemiBold }
        L { x: 16; y: cal.compact ? Math.min(34, cal.compactNoteHeight - 26) : 51; text: "Add a note…"; visible: !memo.text; color: cal.p.dim }
        Flickable {
            id: notes
            x: 16; y: cal.compact ? Math.min(34, cal.compactNoteHeight - 26) : 51; width: parent.width - 32; height: cal.compact ? parent.height - y - 6 : 153; clip: true; contentHeight: memo.height
            TextEdit {
                id: memo
                objectName: "dayEditor"
                width: notes.width; height: Math.max(notes.height, contentHeight); selectByMouse: true
                readOnly: cal.loading
                textFormat: TextEdit.PlainText; font.pixelSize: cal.compact ? 13 : 15; wrapMode: TextEdit.Wrap; color: cal.p.fg
                onCursorRectangleChanged: {
                    const r = cursorRectangle;
                    notes.contentY = Math.max(Math.min(notes.contentY,r.y),r.y+r.height-notes.height,0);
                }
                onTextChanged: if (!cal.loading) {cal.dirty = true; saveTimer.restart();}
            }
        }
        L { x: cal.compact ? (parent.width - width - 14) : 16
            y: cal.compact ? 5 : 216
            text: cal.dirty && saveTimer.running ? "Editing…" : cal.status
            font.pixelSize: 12; color: cal.p.dim; width: cal.compact ? 113 : 214
            horizontalAlignment: cal.compact ? Text.AlignRight : Text.AlignLeft
            elide: Text.ElideRight }
    }
}
