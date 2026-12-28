pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: marker

    required property string tag
    required property url icon
    required property color fallbackColor

    width: 16
    height: 16

    Image {
        id: artwork
        objectName: "spaceIcon" + marker.tag
        anchors.fill: parent
        source: marker.icon
        sourceSize: Qt.size(32, 32)
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        visible: status === Image.Ready
    }

    Emblem {
        objectName: "spaceFallback" + marker.tag
        x: (marker.width - width) / 2
        y: (marker.height - height) / 2
        symbol: "panels-top-left"
        color: marker.fallbackColor
        font.pixelSize: 14
        visible: artwork.status !== Image.Ready
    }
}
