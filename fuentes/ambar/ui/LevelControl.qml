pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Slider {
    id: instrument
    required property var p
    property string symbol: "volume-2"
    property string label: "Volume"
    property int minimum: 0
    property bool showDetails: true
    readonly property bool adjusting: pressed
    signal setTo(int percent)

    from: minimum
    to: 100
    stepSize: 1
    snapMode: Controls.Slider.SnapAlways
    wheelEnabled: true
    leftPadding: horizontal ? (showDetails ? 30 : 8) : 0
    rightPadding: horizontal ? (showDetails ? 46 : 8) : 0
    topPadding: horizontal ? 0 : (showDetails ? 30 : 8)
    bottomPadding: horizontal ? 0 : (showDetails ? 32 : 8)
    implicitWidth: horizontal ? 190 : 44
    implicitHeight: horizontal ? (showDetails ? 40 : 34) : 160
    Accessible.name: label
    onMoved: setTo(Math.round(value))

    handle: Item {}
    background: Rectangle {
        radius: 8
        color: instrument.p.control || instrument.p.deep || instrument.p.bg
        border.width: 1
        border.color: instrument.visualFocus ? (instrument.p.focus || instrument.p.amber) : Qt.alpha(instrument.p.line, 0.72)
        Rectangle {
            id: guide
            objectName: "levelTrack"
            x: instrument.horizontal ? instrument.leftPadding : (parent.width - width) / 2
            y: instrument.horizontal ? (parent.height - height) / 2 : instrument.topPadding
            width: instrument.horizontal ? instrument.availableWidth : 6
            height: instrument.horizontal ? 5 : instrument.availableHeight
            radius: 2
            color: instrument.p.line
            Rectangle {
                anchors.bottom: parent.bottom
                width: instrument.horizontal ? parent.width * instrument.position : parent.width
                height: instrument.horizontal ? parent.height : parent.height * instrument.position
                radius: guide.radius
                color: instrument.p.amber
            }
            Rectangle {
                x: instrument.horizontal ? (guide.width - width) * instrument.position : -2
                y: instrument.horizontal ? -2 : (guide.height - height) * (1 - instrument.position)
                width: instrument.horizontal ? 3 : 10
                height: instrument.horizontal ? 9 : 3
                radius: 1
                color: instrument.p.peach
            }
        }
        Emblem {
            visible: instrument.showDetails
            x: instrument.horizontal ? 7 : (parent.width - width) / 2
            y: instrument.horizontal ? (parent.height - height) / 2 : parent.height - height - 7
            symbol: instrument.symbol
            color: instrument.p.amber
            font.pixelSize: 15
        }
        Text {
            visible: instrument.showDetails
            width: instrument.horizontal ? 36 : parent.width
            height: instrument.horizontal ? parent.height : 27
            x: instrument.horizontal ? parent.width - width - 5 : 0
            color: instrument.p.soft
            horizontalAlignment: instrument.horizontal ? Text.AlignRight : Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Math.round(instrument.value) + "%"
            font.family: "JetBrains Mono"
            font.pixelSize: 10
            font.weight: Font.Medium
        }
    }
}
