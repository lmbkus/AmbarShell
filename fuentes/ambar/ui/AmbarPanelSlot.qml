import QtQuick
import "Motion.js" as Motion

FocusScope {
    required property bool leftEdge
    required property int portion
    readonly property real room: Math.max(1,parent.height - 61)
    readonly property real fit: Motion.edgeScale(parent.width, room, portion)
    readonly property int inset: 10
    width: 422
    height: Math.min(930, room/Math.max(0.01,fit))
    scale: fit
    transformOrigin: leftEdge ? Item.Left : Item.Right
    x: leftEdge ? inset : parent.width - width - inset
    y: (parent.height - height) / 2 + 20.5
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
}
