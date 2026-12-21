import QtQuick
import "Motion.js" as Motion

MouseArea {
    id: hit
    required property var p
    required property bool leftEdge
    required property bool hoverOnly
    required property int speed
    objectName: leftEdge ? "leftGrip" : "rightGrip"
    width: 12
    height: 76
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: leftEdge ? "Notepad and Paint" : "Activity"
    signal activate()
    onClicked: activate()
    Accessible.onPressAction: activate()
    property real hover: containsMouse ? 1 : 0
    Behavior on hover {
        NumberAnimation { duration: Math.min(150, hit.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: hit.leftEdge ? 0 : hit.width - width
        width: 3 + 9*hit.hover
        height: hit.height - 18 + 15*hit.hover - (hit.pressed ? 5 : 0)
        radius: width/2
        color: hit.containsMouse ? hit.p.bg : hit.p.fg
        Behavior on color { ColorAnimation { duration: Math.min(hit.speed,130) } }
        readonly property real resting: hit.hoverOnly ? 0 : 0.24
        opacity: resting + hit.hover*(0.96-resting)
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: (hit.leftEdge ? -1 : 1)*(1-hit.hover)
            opacity: hit.hover*hit.hover
            scale: 0.82 + hit.hover*0.18
            color: Motion.edgeColor(hit.leftEdge,hit.p,hit.p.amber)
            text: hit.leftEdge ? "›" : "‹"
            font.pixelSize: 17
        }
    }
}
