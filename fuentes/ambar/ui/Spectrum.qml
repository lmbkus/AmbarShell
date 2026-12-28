pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: visual
    required property var levels
    required property var colors
    required property bool orbit
    property string family: "Inter"
    property bool animate: true
    property bool unavailable: false
    readonly property color tone: colors.amber
    readonly property real peak: Math.max(0,...levels)
    Rectangle {
        visible: visual.orbit
        anchors.centerIn: parent
        width: 81; height: width; radius: width/2
        color: Qt.alpha(visual.tone,0.08)
        border.width: 1
        border.color: Qt.alpha(visual.tone,0.16)
        Text {
            anchors.centerIn: parent
            color: visual.tone
            text: visual.unavailable ? "CAVA?" : "♫"
            font.family: visual.family
            font.pixelSize: visual.unavailable ? 13 : 26
            scale: 1 + visual.peak * 0.16
        }
    }
    Text {
        x: 19; y: 15
        visible: !visual.orbit
        color: visual.colors.fg
        text: visual.unavailable ? "CAVA unavailable" : "CAVA"
        font.family: visual.family; font.pixelSize: 11; font.letterSpacing: 1.5; font.weight: Font.DemiBold
    }
    Row {
        visible: !visual.orbit
        anchors.right: parent.right; anchors.rightMargin: 20
        y: 20; spacing: 3
        Repeater {
            model: 5
            Rectangle {
                required property int index
                width: 9; height: 4; radius: 2
                color: visual.peak > index * 0.2 ? visual.tone : Qt.alpha(visual.colors.fg,0.14)
            }
        }
    }
    Repeater {
        model: 32
        Item {
            id: segment
            required property int index
            readonly property real level: visual.levels[index] || 0
            objectName: "level"+index
            x: visual.orbit ? visual.width/2 : 20+(index+0.5)*(visual.width-40)/32
            y: visual.orbit ? visual.height/2 : visual.height-19
            rotation: visual.orbit ? index*11.25 : 0
            Rectangle {
                width: visual.orbit ? 5 : 5.8
                height: 4 + segment.level * (visual.orbit ? 37 : 61)
                x: -width/2
                y: -height - (visual.orbit ? 46 : 0)
                radius: width/2
                opacity: 0.52 + 0.48 * segment.level
                color: segment.index % 4 === 0 ? visual.colors.peach || visual.tone : visual.tone
                Behavior on height { NumberAnimation { duration: visual.animate ? 50 : 0 } }
            }
        }
    }
}
