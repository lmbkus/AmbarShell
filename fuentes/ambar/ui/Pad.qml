pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

FocusScope {
    id: pad
    objectName: "pad"
    required property var p
    required property var bridge
    signal dismiss()
    property bool live: true
    property bool paint: false
    property int speed: 280
    property real transition: 1
    property var redoStack: []
    property var cleared: []
    property var paths: []
    property bool ready: false
    property string message: ""
    focus: live
    onPaintChanged: {
        if (speed) tabMotion.restart();
        message = "";
        if (paint && !ready && bridge) bridge.request("paint");
    }
    NumberAnimation {
        id: tabMotion
        target: pad; property: "transition"; from: 0; to: 1
        duration: Math.round(pad.speed*0.72)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curve
    }
    function copyAll() {
        if (!editor.length) return;
        const a = editor.selectionStart, b = editor.selectionEnd;
        const reverse = editor.cursorPosition === a;
        const scroll = page.contentY;
        editor.selectAll();
        editor.copy();
        editor.select(reverse ? b : a, reverse ? a : b);
        page.contentY = scroll;
        editor.forceActiveFocus();
    }
    function clearDrawing() {
        if (!paths.length) return;
        cleared = paths;
        redoStack = [];
        paths = [];
        commit();
    }
    function undo() {
        if (paths.length) {
            redoStack = redoStack.concat([paths[paths.length-1]]);
            paths = paths.slice(0,-1);
        } else if (cleared.length) {
            redoStack = redoStack.concat([null]);
            paths = cleared;
            cleared = [];
        } else return;
        commit();
    }
    function redo() {
        if (!redoStack.length) return;
        const next = redoStack[redoStack.length-1];
        redoStack = redoStack.slice(0,-1);
        if (next === null) {
            cleared = paths;
            paths = [];
        } else paths = paths.concat([next]);
        commit();
    }
    function commit() {
        board.redraw();
        if (bridge) bridge.request("paint",{paths:paths});
    }
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) { dismiss(); event.accepted = true; return; }
        if (!paint || !(event.modifiers & Qt.ControlModifier)) return;
        if (event.key === Qt.Key_Z || event.key === Qt.Key_Y) {
            if (event.key === Qt.Key_Y || (event.modifiers & Qt.ShiftModifier)) redo();
            else undo();
            event.accepted = true;
        } else if (event.key === Qt.Key_S && ready && bridge) {
            bridge.request("export");
            event.accepted = true;
        }
    }
    Connections {
        target: pad.bridge || null
        function onResult(op, data) {
            if (op !== "paint" && op !== "export") return;
            pad.message = data.error || "";
            if (data.error) return;
            if (op === "paint" && data.paths && !pad.ready) {
                pad.paths = data.paths;
                pad.ready = true;
                board.redraw();
            } else if (op === "export" && !board.save(data.path)) pad.message = "Could not export";
        }
    }
    component Caption: Text {
        font.family: "Inter"; font.pixelSize: 13; color: pad.p.dim
        textFormat: Text.PlainText; elide: Text.ElideRight
    }
    MouseArea {
        objectName: "swipeHeader"
        width: parent.width; height: heading.height
        property real origin
        onPressed: m => origin = m.x
        onReleased: m => { if (origin - m.x > 48) pad.dismiss(); }
    }
    AmbarPanelHeader {
        id: heading
        width: parent.width
        p: pad.p
        motion: pad.speed
        glyph: pad.paint ? "paintbrush" : "notebook-pen"
        title: qsTr("Notepad & Paint")
        detail: pad.paint ? qsTr("%1 strokes").arg(pad.paths.length)
                          : qsTr("%1 characters").arg(editor.length)
        onDismiss: pad.dismiss()
    }
    AmbarPanelTabs {
        id: tabs
        objectName: "padTabs"
        anchors.top: heading.bottom
        anchors.topMargin: 10
        width: parent.width
        p: pad.p
        motion: pad.speed
        labels: [qsTr("Notepad"), qsTr("Paint")]
        glyphs: ["notebook-pen", "paintbrush"]
        currentIndex: pad.paint ? 1 : 0
        buttonPrefix: "tool"
        onActivated: index => {
            pad.paint = index === 1;
            if (pad.paint) pad.forceActiveFocus();
            else editor.forceActiveFocus();
        }
    }
    Rectangle {
        objectName: "notePaper"
        anchors.top: tabs.bottom
        anchors.topMargin: 10
        anchors.bottom: noteActions.top
        anchors.bottomMargin: 12
        width: parent.width
        radius: 15
        color: pad.p.panel
        border.color: Qt.alpha(pad.p.line, 0.62)
        visible: !pad.paint
        opacity: pad.transition
        Caption {
            x: 15; y: 14
            text: qsTr("Write a note…")
            visible: !editor.length && !editor.preeditText
            font.pixelSize: 15
        }
        Flickable {
            id: page
            anchors.fill: parent; anchors.margins: 14
            clip: true; contentWidth: width; contentHeight: editor.height
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: editor
                objectName: "noteEditor"
                width: page.width; height: Math.max(page.height, contentHeight)
                focus: pad.live && !pad.paint
                font.family: "Inter"; font.pixelSize: 16; font.weight: Font.Normal
                color: pad.p.fg
                selectionColor: pad.p.amber
                selectedTextColor: pad.p.ink
                Accessible.name: qsTr("Note")
                textFormat: TextEdit.PlainText; wrapMode: TextEdit.Wrap
                selectByMouse: true
                onCursorRectangleChanged: {
                    const r = cursorRectangle;
                    if (r.y < page.contentY) page.contentY = r.y;
                    else if (r.y + r.height > page.contentY + page.height)
                        page.contentY = r.y + r.height - page.height;
                }
            }
        }
    }
    component ToolButton: DeskButton {
        p: pad.p
        motion: pad.speed
    }
    Row {
        id: noteActions
        objectName: "noteActions"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8
        visible: !pad.paint
        opacity: pad.transition
        ToolButton {
            objectName: "trashNote"
            height: 36
            glyph: "trash-2"
            label: qsTr("Clear")
            enabled: editor.length > 0
            onHit: { editor.text = ""; page.contentY = 0; editor.forceActiveFocus(); }
        }
        ToolButton {
            objectName: "copyNote"
            height: 36
            glyph: "copy"
            label: qsTr("Copy all")
            chosen: true
            enabled: editor.length > 0
            onHit: pad.copyAll()
        }
    }
    Item {
        id: paintPage
        anchors.top: tabs.bottom
        anchors.topMargin: 10
        anchors.bottom: paintMessage.visible ? paintMessage.top : parent.bottom
        anchors.bottomMargin: paintMessage.visible ? 6 : 0
        width: parent.width
        visible: pad.paint
        opacity: pad.transition
        property int brush: 0
        property int weight: 3
        readonly property int eraser: -1
        readonly property var colors: [pad.p.amber, pad.p.fg, pad.p.coral, pad.p.green || "#a1c5ad", "#78b8eb", "#cda1fb"]
        Rectangle {
            id: tools
            width: parent.width; height: 43; radius: 13
            color: pad.p.panel
            border.color: Qt.alpha(pad.p.line, 0.62)
            Row {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Repeater {
                    model: paintPage.colors
                    Rectangle {
                        id: swatch
                        required property int index
                        required property color modelData
                        width: 28; height: 28; radius: 8
                        color: paintPage.brush === index ? pad.p.selected : "transparent"
                        border.color: paintPage.brush === index ? pad.p.focus : "transparent"
                        Rectangle {
                            anchors.centerIn: parent
                            width: 18; height: 18; radius: 5
                            color: swatch.modelData
                        }
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: qsTr("Brush color %1").arg(index + 1)
                        Accessible.checked: paintPage.brush === index
                        Accessible.onPressAction: paintPage.brush = index
                        NotchHit { onClicked: paintPage.brush = swatch.index }
                    }
                }
            }
            ToolButton {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                label: qsTr("Eraser"); glyph: "eraser"
                segmented: true
                chosen: paintPage.brush === paintPage.eraser
                onHit: paintPage.brush = paintPage.eraser
            }
        }
        Rectangle {
            id: paintSurface
            anchors.top: tools.bottom
            anchors.topMargin: 9
            anchors.bottom: paintActions.top
            anchors.bottomMargin: 12
            width: parent.width; radius: 15
            color: pad.p.control
            border.color: Qt.alpha(pad.p.line, 0.72)
        }
        Canvas {
            id: board
            objectName: "paintCanvas"
            anchors.fill: paintSurface
            anchors.margins: 6
            enabled: pad.ready
            property var stroke: null
            property bool restorePaths: true
            property int drawn: 0
            function redraw() {
                restorePaths = true;
                requestPaint();
            }
            function finish() {
                if (!stroke) return;
                pad.redoStack = [];
                pad.paths = pad.paths.concat([stroke]);
                stroke = null;
                pad.commit();
            }
            function draw(ctx, s, start = 0) {
                const a = s.points;
                ctx.beginPath();
                const erasing = s.erase || (s.color === "#18171d" && s.size === 21);
                ctx.globalCompositeOperation = erasing ? "destination-out" : "source-over";
                ctx.strokeStyle = erasing ? "#ffffff" : s.color;
                ctx.lineWidth = s.size;
                ctx.lineCap = ctx.lineJoin = "round";
                ctx.moveTo(a[start]*width, a[start+1]*height);
                if (!start) ctx.lineTo(a[0]*width+0.01,a[1]*height);
                for (let i = start+2; i < a.length; i += 2) ctx.lineTo(a[i]*width, a[i+1]*height);
                ctx.stroke();
            }
            onPaint: {
                const ctx = getContext("2d");
                if (restorePaths) {
                    ctx.clearRect(0, 0, width, height);
                    for (const path of pad.paths) draw(ctx, path);
                    restorePaths = false;
                    drawn = 0;
                }
                if (stroke && drawn < stroke.points.length) {
                    draw(ctx, stroke, Math.max(0, drawn - 2));
                    drawn = stroke.points.length;
                }
            }
            onVisibleChanged: if (visible) redraw()
            onAvailableChanged: if (available) redraw()
            onWidthChanged: redraw()
            onHeightChanged: redraw()
            MouseArea {
                anchors.fill: parent
                onPressed: m => {
                    pad.forceActiveFocus();
                    const erasing = paintPage.brush === paintPage.eraser;
                    board.drawn = 0;
                    board.stroke = {
                        size: erasing ? 21 : paintPage.weight,
                        erase: erasing,
                        color: erasing ? "" : paintPage.colors[paintPage.brush],
                        points: [m.x/width, m.y/height]
                    };
                    board.requestPaint();
                }
                onPositionChanged: m => {
                    if (!board.stroke) return;
                    board.stroke.points.push(m.x/width,m.y/height);
                    board.requestPaint();
                }
                onReleased: board.finish()
                onCanceled: board.finish()
            }
        }
        Row {
            id: paintActions
            anchors.bottom: parent.bottom; anchors.right: parent.right; spacing: 6
            ToolButton { label: paintPage.weight + " px"; onHit: paintPage.weight = paintPage.weight % 12 + 3 }
            ToolButton { label: qsTr("Undo"); enabled: pad.paths.length > 0 || pad.cleared.length > 0; onHit: pad.undo() }
            ToolButton { label: qsTr("Redo"); enabled: pad.redoStack.length > 0; onHit: pad.redo() }
            ToolButton { objectName: "clearDrawing"; label: qsTr("Clear"); enabled: pad.paths.length > 0; onHit: pad.clearDrawing() }
            ToolButton { label: qsTr("Export PNG"); enabled: pad.ready && !!pad.bridge; chosen: true; onHit: pad.bridge.request("export") }
        }
    }
    Caption {
        id: paintMessage
        anchors.bottom: parent.bottom; width: parent.width
        visible: pad.paint && !!pad.message
        color: pad.p.coral
        text: pad.message
    }
}
