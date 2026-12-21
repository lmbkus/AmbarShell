pragma ComponentBehavior: Bound
import QtQuick

FocusScope {
    id: host
    required property var p
    required property var bridge
    property int side: 0
    property string effect: "slide"
    readonly property bool inMotion: leftPanel.moving || rightPanel.moving
    property int portion: 41
    property int speed: 280
    readonly property bool exposed: side !== 0 || leftPanel.slide > 0 || rightPanel.slide > 0
    signal dismiss()
    focus: side !== 0
    Keys.priority: Keys.BeforeItem
    Keys.onEscapePressed: host.dismiss()
    enabled: side !== 0
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: host.dismiss()
    }
    EdgePane {
        id: leftPanel
        leftEdge: true
        opened: host.side === 1
        p: host.p
        bridge: host.bridge
        portion: host.portion
        speed: host.speed
        effect: host.effect
        onDismiss: host.dismiss()
    }
    EdgePane {
        id: rightPanel
        leftEdge: false
        opened: host.side === 2
        p: host.p
        bridge: host.bridge
        portion: host.portion
        speed: host.speed
        effect: host.effect
        onDismiss: host.dismiss()
    }
}
