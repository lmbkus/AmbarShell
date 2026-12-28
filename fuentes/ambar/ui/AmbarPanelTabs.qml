pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: tabs
    required property var p
    required property var labels
    required property var glyphs
    required property int currentIndex
    required property string buttonPrefix
    property int motion: 0
    signal activated(int index)
    height: 40
    radius: 13
    color: p.deep
    border.color: Qt.alpha(p.line, 0.62)

    Row {
        id: strip
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4
        Repeater {
            model: tabs.labels
            DeskButton {
                required property int index
                required property string modelData
                objectName: tabs.buttonPrefix + index
                p: tabs.p
                segmented: true
                motion: tabs.motion
                width: (strip.width - (tabs.labels.length - 1) * strip.spacing) / tabs.labels.length
                height: strip.height
                glyph: tabs.glyphs[index]
                label: modelData
                chosen: tabs.currentIndex === index
                onHit: tabs.activated(index)
            }
        }
    }
}
