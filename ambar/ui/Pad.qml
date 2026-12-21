pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

FocusScope {
    id: pad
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
    onLiveChanged: if (live && paint) paint = false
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
        board.requestPaint();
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
                board.requestPaint();
            } else if (op === "export" && !board.save(data.path)) pad.message = "Could not export";
        }
    }
    component Caption: Text {
        font.family: "Inter"; font.pixelSize: 13; color: pad.p.dim
        textFormat: Text.PlainText; elide: Text.ElideRight
    }
    MouseArea {
        objectName: "swipeHeader"
        width: parent.width; height: 44
        property real origin
        onPressed: m => origin = m.x
        onReleased: m => { if (origin - m.x > 48) pad.dismiss(); }
    }
    Row {
        objectName: "padTabs"
        spacing: 6
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
            model: ["Notepad","Paint"]
            DeskButton {
                required property int index
                required property string modelData
                objectName: "tool"+index; width: index ? 59 : 80
                label: modelData; p: pad.p; chosen: pad.paint === !!index
                onHit: { pad.paint = !!index; if (!index) editor.forceActiveFocus(); else pad.forceActiveFocus(); }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 48; anchors.bottomMargin: 58
        radius: 14
        color: pad.p.panel
        visible: !pad.paint
        opacity: pad.transition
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
                font.family: "Inter"; font.pixelSize: 16
                color: pad.p.fg; selectionColor: pad.p.line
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
    component NoteAction: Rectangle {
        id: action
        required property bool trash
        readonly property color ink: !trash ? pad.p.bg : hit.containsMouse ? pad.p.coral : pad.p.soft
        signal pressed()
        width: 42; height: 42; radius: 21
        enabled: editor.length > 0
        opacity: enabled ? 1 : 0.42
        color: !trash ? pad.p.amber : hit.containsMouse ? Qt.alpha(pad.p.coral,0.14) : pad.p.panel
        scale: pad.speed && hit.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Math.min(105,pad.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        Behavior on color { ColorAnimation { duration: Math.min(110,pad.speed) } }
        Accessible.role: Accessible.Button
        Accessible.name: trash ? "Clear" : "Copy all"
        Accessible.onPressAction: if (enabled) pressed()
        Canvas {
            width: 24; height: 24
            anchors.centerIn: parent
            property color tint: action.ink
            onTintChanged: requestPaint()
            onPaint: {
                const c = getContext("2d");
                c.reset();
                c.lineWidth = 1.9;
                c.lineCap = c.lineJoin = "round";
                c.strokeStyle = tint;
                c.beginPath();
                if (action.trash) {
                    c.moveTo(3,6); c.lineTo(21,6);
                    c.moveTo(9,6); c.lineTo(9,3); c.lineTo(15,3); c.lineTo(15,6);
                    c.moveTo(5,6); c.lineTo(6,19); c.quadraticCurveTo(6,21,8,21);
                    c.lineTo(16,21); c.quadraticCurveTo(18,21,18,19); c.lineTo(19,6);
                    c.moveTo(10,10); c.lineTo(10,17); c.moveTo(14,10); c.lineTo(14,17);
                } else {
                    c.roundedRect(8,8,13,13,2.5,2.5);
                    c.moveTo(5,16); c.quadraticCurveTo(3,16,3,14);
                    c.lineTo(3,5); c.quadraticCurveTo(3,3,5,3);
                    c.lineTo(14,3); c.quadraticCurveTo(16,3,16,5);
                }
                c.stroke();
            }
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onClicked: action.pressed()
        }
    }
    Row {
        objectName: "noteActions"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 12
        visible: !pad.paint
        opacity: pad.transition
        NoteAction {
            objectName: "trashNote"
            trash: true
            onPressed: { editor.text = ""; page.contentY = 0; editor.forceActiveFocus(); }
        }
        NoteAction {
            objectName: "copyNote"
            trash: false
            onPressed: pad.copyAll()
        }
    }
    Item {
        id: paintPage
        anchors.fill: parent; anchors.topMargin: 52; anchors.bottomMargin: 31
        visible: pad.paint
        opacity: pad.transition
        property int brush: 0
        property int weight: 3
        property var colors: [pad.p.amber, pad.p.fg, pad.p.coral, pad.p.green, "#78b8eb", "#cda1fb", "#18171d"]
        Row {
            spacing: 9
            Repeater {
                model: paintPage.colors
                Rectangle {
                    required property int index
                    required property string modelData
                    width: 29; height: 29; radius: 15; color: modelData
                    border.width: paintPage.brush === index ? 3 : 0; border.color: pad.p.soft
                    MouseArea { anchors.fill: parent; onClicked: paintPage.brush = parent.index }
                }
            }
            DeskButton { label: "Eraser"; p: pad.p; chosen: paintPage.brush === 7; onHit: paintPage.brush = 7 }
        }
        Canvas {
            id: board
            y: 44; height: parent.height - 90; width: parent.width
            enabled: pad.ready
            property var stroke: null
            function draw(ctx, s) {
                const a = s.points;
                ctx.beginPath();
                ctx.strokeStyle = s.color;
                ctx.lineWidth = s.size;
                ctx.lineCap = ctx.lineJoin = "round";
                ctx.moveTo(a[0]*width, a[1]*height);
                ctx.lineTo(a[0]*width+0.01,a[1]*height);
                for (let i = 2; i < a.length; i += 2) ctx.lineTo(a[i]*width, a[i+1]*height);
                ctx.stroke();
            }
            onPaint: {
                const ctx = getContext("2d");
                ctx.fillStyle = "#18171d";
                ctx.fillRect(0,0,width,height);
                for (const path of pad.paths) draw(ctx,path);
                if (stroke) draw(ctx,stroke);
            }
            onVisibleChanged: if (visible) requestPaint()
            MouseArea {
                anchors.fill: parent
                onPressed: m => {
                    pad.forceActiveFocus();
                    const eraser = paintPage.brush === 7;
                    board.stroke = {size: eraser ? 21 : paintPage.weight, color: eraser ? "#18171d" : paintPage.colors[paintPage.brush], points:[m.x/width,m.y/height]};
                    board.requestPaint();
                }
                onPositionChanged: m => {
                    if (!board.stroke) return;
                    board.stroke.points.push(m.x/width,m.y/height);
                    board.requestPaint();
                }
                onReleased: {
                    pad.redoStack = [];
                    if (board.stroke) pad.paths = pad.paths.concat([board.stroke]);
                    board.stroke = null;
                    pad.commit();
                }
                onCanceled: {
                    if (board.stroke) {
                        pad.paths = pad.paths.concat([board.stroke]);
                        pad.redoStack = [];
                        board.stroke = null;
                        pad.commit();
                    }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; spacing: 6
            DeskButton { p: pad.p; label: paintPage.weight + " px"; onHit: paintPage.weight = paintPage.weight % 12 + 3 }
            DeskButton { p: pad.p; label: "Undo"; enabled: pad.paths.length > 0 || pad.cleared.length > 0; onHit: {pad.undo();} }
            DeskButton { p: pad.p; label: "Redo"; enabled: pad.redoStack.length > 0; onHit: pad.redo() }
            DeskButton { objectName: "clearDrawing"; p: pad.p; label: "Clear"; enabled: pad.paths.length > 0; onHit: pad.clearDrawing() }
            DeskButton { p: pad.p; label: "Export PNG"; enabled: pad.ready; chosen: true; onHit: pad.bridge.request("export") }
        }
    }
    Caption {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 0; width: parent.width
        visible: pad.paint && !!pad.message
        color: pad.p.coral
        text: pad.message
    }
}
