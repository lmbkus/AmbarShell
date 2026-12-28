pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: header
    required property var p
    required property string title
    required property string glyph
    property string detail: ""
    property bool closable: true
    property int motion: 0
    signal dismiss()
    implicitHeight: 46

    Rectangle {
        id: tile
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(38, parent.height)
        height: width
        radius: 12
        color: header.p.selected
        border.color: Qt.alpha(header.p.focus, 0.22)
        Emblem {
            anchors.centerIn: parent
            symbol: header.glyph
            color: header.p.focus
            font.pixelSize: 21
        }
    }
    Column {
        anchors.left: tile.right
        anchors.leftMargin: 11
        anchors.right: closeButton.visible ? closeButton.left : parent.right
        anchors.rightMargin: closeButton.visible ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        NotchLabel {
            width: parent.width
            paletteData: header.p
            text: header.title
            font.pixelSize: 20
        }
        NotchLabel {
            width: parent.width
            paletteData: header.p
            text: header.detail
            visible: !!text
            color: header.p.dim
            font.weight: Font.Medium
            font.pixelSize: 11
        }
    }
    NotchButton {
        id: closeButton
        objectName: "closeSidePanel"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: header.closable
        paletteData: header.p
        motionTime: header.motion
        flat: true
        glyph: "x"
        iconSize: 16
        width: 34; height: 34; radius: 12
        Accessible.name: qsTr("Close panel")
        onPressed: header.dismiss()
    }
}
