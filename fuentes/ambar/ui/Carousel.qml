pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Item {
    id: carousel
    property var items: []
    property int selected: 0
    property int speed: 290
    property color accent: "#ffb460"
    property color ink: "white"
    property color bg: "#211c1a"
    property string currentPath: ""
    signal choose(int index)
    signal slide(int delta)
    property real offset: 0
    readonly property real cursor: selected + offset
    function moveFrom(previous, steps) {
        shift.stop();
        offset = speed && items.length > 1 ? previous - steps : 0;
        const distance = Math.max(1, Math.abs(offset));
        Motion.retarget(shift, offset, 0, Math.min(speed, 225 / Math.sqrt(distance)));
    }
    onSpeedChanged: if (!speed) { shift.stop(); offset = 0; }
    onItemsChanged: { shift.stop(); offset = 0; }
    NumberAnimation {
        id: shift
        target: carousel
        property: "offset"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
    }
    Item {
        id: reel
        anchors.fill: parent
        clip: true
        Repeater {
            model: 5
            delegate: Item {
                id: slide
                required property int index
                readonly property int slot: Math.floor((carousel.cursor-index+2.5)/5)*5+index
                readonly property int position: carousel.items.length
                    ? ((slot % carousel.items.length) + carousel.items.length) % carousel.items.length : -1
                readonly property var card: carousel.items[position] || ({})
                visible: position >= 0 && (carousel.items.length > 1 || slot === 0)
                readonly property real distance: Math.min(1,Math.abs(slot-carousel.cursor))
                x: (reel.width - width) / 2
                transform: Translate { x: (slide.slot - carousel.cursor) * slide.width }
                width: 312
                height: reel.height
                scale: 1-0.18*distance
                opacity: 1-0.52*distance
                Rectangle {
                    x: 3; y: 3
                    width: 306; height: 174
                    color: carousel.bg
                    clip: true
                    Text {
                        anchors.centerIn: parent
                        visible: !!slide.card.unavailable
                        text: "No preview"
                        font.family: "Inter"
                        font.pixelSize: 14
                        color: carousel.ink
                    }
                    Image {
                        anchors.fill: parent
                        source: slide.card.image || ""
                        sourceSize.width: 560
                        asynchronous: true
                        retainWhileLoading: true
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -14
                        color: "transparent"
                        radius: 29; border.width: 14; border.color: carousel.bg
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: 16
                        border.width: 2
                        border.color: carousel.accent
                        opacity: 1-slide.distance
                    }
                    Rectangle {
                        x: 12; y: 12
                        visible: slide.card.path === carousel.currentPath
                        color: "#bf141216"; radius: 11; width: 61; height: 23
                        Text { anchors.centerIn: parent; text: "Current"; color: "white"; font.family: "Inter"; font.pixelSize: 11 }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 190
                    spacing: 12
                    Text {
                        height: 20; width: Math.min(172,implicitWidth)
                        text: slide.card.name || ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: carousel.ink; font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: 14
                        verticalAlignment: Text.AlignVCenter
                    }
                    Row {
                        y: 5; spacing: 4
                        Repeater {
                            model: slide.card.swatches || []
                            Rectangle {
                                required property string modelData
                                width: 10; height: 10; radius: 5; color: modelData
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: slide.slot === carousel.selected ? carousel.choose(slide.position) : carousel.slide(slide.slot-carousel.selected)
                }
            }
        }
    }
    WheelHandler {
        target: null
        onWheel: e => { if (e.angleDelta.y) carousel.slide(e.angleDelta.y < 0 ? 1 : -1); }
    }
}
