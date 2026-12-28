pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

AmbarPanelSlot {
    id: sheet
    required property bool opened
    required property var p
    required property var bridge
    required property int speed
    required property string effect
    signal dismiss()
    objectName: leftEdge ? "sketchPane" : "activityPane"
    readonly property bool moving: motion.running
    readonly property real travel: (1-slide) * (effect === "slide" ? width*fit + inset : effect === "glide" ? 64 : 0)
    property bool visited: false
    property int activityTab: 0
    property real slide: 0
    NumberAnimation {
        id: motion
        target: sheet
        property: "slide"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
    }
    onSpeedChanged: if (!speed) Motion.retarget(motion, slide, opened ? 1 : 0, 0)
    onOpenedChanged: {
        if (opened) visited = true;
        Motion.retarget(motion, slide, opened ? 1 : 0, speed * (opened ? 1 : 0.78));
    }
    Component.onCompleted: {
        if (opened && !visited) {
            visited = true;
            slide = 1;
        }
    }
    z: opened ? 1 : 0
    visible: opened || slide > 0
    enabled: opened
    focus: opened
    transform: Translate {
        x: sheet.leftEdge ? -sheet.travel : sheet.travel
        y: sheet.effect === "rise" ? 18 * (1 - sheet.slide) : 0
    }
    opacity: effect === "slide" ? 1 : slide
    AmbarPanel {
        anchors.fill: parent
        p: sheet.p
    }
    Loader {
        anchors.fill: parent
        anchors.margins: 16
        active: sheet.leftEdge ? sheet.visited : sheet.visible
        sourceComponent: sheet.leftEdge ? studio : monitor
        focus: sheet.opened
    }
    Component {
        id: monitor
        TaskView {
            speed: sheet.speed; p: sheet.p; bridge: sheet.bridge; live: sheet.opened
            tab: sheet.activityTab
            onTabChanged: sheet.activityTab = tab
            onDismiss: sheet.dismiss()
        }
    }
    Component { id: studio; Pad { live: sheet.opened; onDismiss: sheet.dismiss(); speed: sheet.speed; p: sheet.p; bridge: sheet.bridge } }
}
