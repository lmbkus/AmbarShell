pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

FocusScope {
    id: sheet
    required property bool leftEdge
    required property bool opened
    required property var p
    required property var bridge
    required property int portion
    required property int speed
    required property string effect
    signal dismiss()
    objectName: leftEdge ? "sketchPane" : "activityPane"
    readonly property color accent: Motion.edgeColor(leftEdge,p,p.amber)
    readonly property bool moving: motion.running
    readonly property real room: Math.max(1,parent.height-72)
    readonly property real sizeLimit: portion <= 41 ? 1 + (portion-41)/60 : 1 + (portion-41)/45
    readonly property real fit: Math.min(sizeLimit, room/416, parent.width/width,
        Math.max(0.8, parent.width*portion/100/(width+20)))
    readonly property real travel: (1-slide) * (effect === "slide" ? width*fit : effect === "glide" ? 64 : 0)
    property bool visited: false
    property real slide: opened ? 1 : 0
    Behavior on slide {
        enabled: sheet.speed > 0
        NumberAnimation {
            id: motion
            duration: Math.round(sheet.speed*(sheet.opened ? 1.08 : 0.86))
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.curve
        }
    }
    onOpenedChanged: if (opened) visited = true
    Component.onCompleted: if (opened) visited = true
    z: opened ? 1 : 0
    visible: opened || slide > 0
    enabled: opened
    focus: opened
    width: 422
    height: Math.min(930, room/Math.max(0.01,fit))
    scale: fit
    transformOrigin: leftEdge ? Item.Left : Item.Right
    x: leftEdge ? -travel : parent.width - width + travel
    y: (parent.height-height)/2 + 18 + (effect === "rise" ? (1-slide)*26 : 0)
    opacity: Math.min(1, slide * 1.35)
    Rectangle {
        anchors.fill: parent
        topLeftRadius: sheet.leftEdge ? 0 : 18
        bottomLeftRadius: topLeftRadius
        topRightRadius: sheet.leftEdge ? 18 : 0
        bottomRightRadius: topRightRadius
        color: Motion.edgeBackground(sheet.leftEdge,sheet.p,sheet.accent)
        Behavior on color { ColorAnimation { duration: Math.min(sheet.speed,130) } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: 18
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        active: sheet.leftEdge ? sheet.visited : sheet.visible
        sourceComponent: sheet.leftEdge ? studio : monitor
        focus: sheet.opened
    }
    Component { id: monitor; TaskView { speed: sheet.speed; p: sheet.p; bridge: sheet.bridge; live: sheet.opened } }
    Component { id: studio; Pad { live: sheet.opened; onDismiss: sheet.dismiss(); speed: sheet.speed; p: sheet.p; bridge: sheet.bridge } }
}
