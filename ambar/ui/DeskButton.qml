import "Motion.js" as Motion
import QtQuick

Rectangle {
    id: chip
    Design { id: design; palette: chip.p }
    required property var p
    property string glyph: ""
    property string label
    property bool chosen: false
    property bool alert: false
    signal hit
    height: 32
    width: Math.max(32, caption.implicitWidth + (glyph && label ? 44 : 24))
    radius: design.radius - 5
    scale: over.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    Behavior on color { ColorAnimation { duration: design.quick } }
    color: chosen ? (alert ? p.coral : p.amber) : over.containsMouse ? p.line : p.panel
    opacity: enabled ? 1 : 0.55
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
        color: chip.chosen ? chip.p.bg : chip.alert ? chip.p.coral : chip.p.fg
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
