import "Motion.js" as Motion
import QtQuick

Rectangle {
    id: chip
    Design { id: design }
    required property var p
    property string glyph: ""
    property string label
    property bool chosen: false
    property bool alert: false
    property bool segmented: false
    property int motion: 0
    signal hit
    height: 32
    width: Math.max(32, caption.implicitWidth + (glyph && label ? 44 : 24))
    radius: design.radius - 7
    scale: motion && over.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Math.min(115, chip.motion); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    Behavior on color { ColorAnimation { duration: Math.min(120, chip.motion) } }
    color: !enabled ? (p.control || p.panel)
        : segmented ? (chosen ? p.selected : over.containsMouse ? p.hover : "transparent")
        : chosen ? (alert ? p.coral : p.amber) : over.containsMouse ? p.hover || p.line : p.control || p.panel
    border.width: !segmented || chosen || activeFocus ? 1 : 0
    border.color: !enabled ? Qt.alpha(p.line, 0.55)
        : activeFocus ? p.focus : segmented ? Qt.alpha(p.focus, 0.32)
        : chosen ? Qt.alpha(p.fg, 0.21) : Qt.alpha(p.line, 0.7)
    opacity: enabled ? 1 : 0.72
    activeFocusOnTab: segmented && enabled && visible
    Accessible.role: segmented ? Accessible.RadioButton : Accessible.Button
    Accessible.name: label || glyph
    Accessible.checked: segmented && chosen
    Accessible.onPressAction: hit()
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) hit(); }
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) hit(); }
    Emblem {
        anchors.verticalCenter: parent.verticalCenter
        x: chip.label ? (chip.width - caption.width - 22) / 2 : (chip.width - width) / 2
        symbol: chip.glyph
        visible: !!chip.glyph
        font.pixelSize: 16
        color: caption.color
    }
    Text {
        id: caption
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: chip.glyph && chip.label ? 11 : 0
        width: Math.min(parent.width - (chip.glyph ? 28 : 6), implicitWidth)
        font.family: design.font
        font.pixelSize: 13
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        color: !chip.enabled ? chip.p.dim
            : chip.chosen ? (chip.segmented ? chip.p.focus : chip.alert ? chip.p.bg : chip.p.ink || chip.p.bg)
            : chip.alert ? chip.p.coral : chip.p.fg
        text: chip.label
        textFormat: Text.PlainText
    }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.hit()
    }
}
