import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var p
    required property var bridge
    required property bool allowed
    required property int side
    required property int speed
    required property int portion
    required property string effect
    required property string handleStyle
    readonly property bool handles: handleStyle !== "keys"
    readonly property bool inMotion: panes.inMotion
    signal select(int number)
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: handles || panes.exposed
    WlrLayershell.namespace: "ambar-edge"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: allowed && side ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        width: win.allowed && win.side !== 0 ? win.width : 0
        height: win.allowed && win.side !== 0 ? win.height : 0
        Region { item: leftGrip.visible ? leftGrip : null }
        Region { item: rightGrip.visible ? rightGrip : null }
    }
    SidePanel {
        id: panes
        anchors.fill: parent
        visible: win.allowed || panes.exposed
        p: win.p
        bridge: win.bridge
        speed: win.speed
        portion: win.portion
        effect: win.effect
        side: win.allowed ? win.side : 0
        onDismiss: win.select(0)
    }
    EdgeHandle {
        id: leftGrip
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        leftEdge: true
        visible: win.allowed && win.handles && win.side !== 1
        p: win.p
        hoverOnly: win.handleStyle === "hover"
        speed: win.speed
        onActivate: win.select(1)
    }
    EdgeHandle {
        id: rightGrip
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        leftEdge: false
        visible: win.allowed && win.handles && win.side !== 2
        p: win.p
        hoverOnly: win.handleStyle === "hover"
        speed: win.speed
        onActivate: win.select(2)
    }
}
