pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Rectangle {
    id: bb
    required property var paletteData
    required property int motionTime
    property string glyph: ""
    property string label: ""
    property int iconSize: 18
    property int labelSize: 13
    property bool stacked: false
    property bool primary: false
    property bool danger: false
    signal pressed
    scale: !bb.motionTime ? 1 : mouse.pressed ? 0.94 : mouse.containsMouse ? 1.025 : 1
    Behavior on scale { NumberAnimation { duration: Math.min(bb.motionTime, 115); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    width: label ? 108 : 38
    height: 38
    radius: 13
    color: danger ? "#ff8077" : primary ? bb.paletteData.amber : mouse.containsMouse ? bb.paletteData.line : bb.paletteData.panel
    Behavior on color {
        ColorAnimation {
            duration: bb.motionTime ? 125 : 0
        }
    }
    Item {
        anchors.centerIn: parent
        readonly property real gap: bb.label && bb.glyph ? (bb.stacked ? 5 : 9) : 0
        width: bb.stacked ? Math.max(icon.width, caption.width) : icon.width + gap + caption.width
        height: bb.stacked ? icon.height + gap + caption.height : Math.max(icon.height, caption.height)
        NotchIcon {
            id: icon
            paletteData: bb.paletteData
            width: bb.glyph ? bb.iconSize : 0
            height: width
            x: bb.stacked ? (parent.width-width)/2 : 0
            y: bb.stacked ? 0 : (parent.height-height)/2
            symbol: bb.glyph
            font.pixelSize: bb.iconSize
            color: bb.primary || bb.danger ? bb.paletteData.bg : bb.paletteData.amber
            visible: !!bb.glyph
        }
        NotchLabel {
            id: caption
            paletteData: bb.paletteData
            x: bb.stacked ? (parent.width-width)/2 : icon.width + parent.gap
            y: bb.stacked ? icon.height + parent.gap : (parent.height-height)/2
            font.pixelSize: bb.labelSize
            text: bb.label
            height: bb.label ? implicitHeight : 0
            color: bb.primary || bb.danger ? bb.paletteData.bg : bb.paletteData.fg
            visible: !!bb.label
        }
    }
    NotchHit {
        id: mouse
        onClicked: bb.pressed()
    }
}
