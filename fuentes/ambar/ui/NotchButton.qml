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
    property bool flat: false
    signal pressed
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: pressed()
    activeFocusOnTab: visible && enabled
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) pressed(); }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) pressed(); }
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) pressed(); }
    border.width: activeFocus ? 1 : 0
    border.color: paletteData.soft
    scale: !bb.motionTime ? 1 : mouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Math.min(bb.motionTime, 115); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    width: label ? 108 : 38
    height: 38
    radius: 9
    color: danger ? bb.paletteData.coral : primary ? bb.paletteData.amber : mouse.containsMouse ? bb.paletteData.line : flat ? "transparent" : bb.paletteData.panel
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
            color: bb.primary || bb.danger ? (bb.paletteData.ink || bb.paletteData.bg) : bb.paletteData.soft
            visible: !!bb.glyph
        }
        FontMetrics { id: captionMetrics; font: caption.font }
        NotchLabel {
            id: caption
            paletteData: bb.paletteData
            x: bb.stacked ? (parent.width-width)/2 : icon.width + parent.gap
            y: bb.stacked ? icon.height + parent.gap : (parent.height-height)/2
            font.pixelSize: bb.labelSize
            text: bb.label
            height: bb.label ? Math.ceil(captionMetrics.height) : 0
            color: bb.primary || bb.danger ? (bb.paletteData.ink || bb.paletteData.bg) : bb.paletteData.fg
            visible: !!bb.label
        }
    }
    NotchHit {
        id: mouse
        onClicked: bb.pressed()
    }
}
