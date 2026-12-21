pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Item {
    id: picker
    objectName: "layoutPicker"
    required property var paletteData
    required property string current
    required property real restingWidth
    required property real details
    required property real spaceAfter
    required property int speed
    required property bool available
    property bool browsing: false
    property int hoveredIndex: -1
    readonly property string preview: others[hoveredIndex] || ""
    required property real spaceBefore
    readonly property var choices: ["Grid", "Master", "Dwindle", "Monocle"]
    readonly property var others: choices.filter(name => name !== current)
    readonly property bool reverse: spaceAfter < others.length * 34
    readonly property real slot: !reverse && spaceAfter >= others.length * 94 ? 94 : 34
    readonly property bool showName: slot === 34 && (reverse ? spaceBefore : spaceAfter) >= others.length * slot + 66 && details < 0.1
    readonly property real extension: slot * others.length + (showName ? 66 : 0)
    readonly property real offset: reverse ? width - restingWidth : 0
    property real progress: browsing ? 1 : 0
    signal choose(string name)
    width: restingWidth + extension * progress
    height: 36
    clip: progress > 0 && progress < 1

    function leave() {
        closeDelay.stop();
        browsing = false;
        hoveredIndex = -1;
    }
    onAvailableChanged: if (!available) leave()
    onEnabledChanged: if (!enabled) leave()
    onVisibleChanged: if (!visible) leave()
    Behavior on progress {
        enabled: picker.available && picker.speed > 0
        NumberAnimation {
            duration: Math.min(picker.speed, 185)
            easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
        }
    }
    HoverHandler {
        enabled: picker.available
        onHoveredChanged: {
            if (hovered) {
                closeDelay.stop();
                picker.browsing = true;
            } else if (picker.browsing) closeDelay.restart();
        }
    }
    Timer { id: closeDelay; interval: 105; onTriggered: picker.leave() }

    Rectangle {
        id: active
        objectName: "layoutSwitch"
        x: picker.offset
        y: 5
        width: picker.restingWidth
        height: 26
        radius: 13
        color: picker.browsing ? picker.paletteData.amber : hit.containsMouse ? picker.paletteData.line : picker.paletteData.panel
        Behavior on color { ColorAnimation { duration: Math.min(115,picker.speed) } }
        TileMap {
            objectName: "layoutGlyph"
            x: 7 + 6 * picker.details
            y: 6
            width: 18
            height: 14
            layout: picker.current.toLowerCase()
            ink: picker.browsing ? picker.paletteData.bg : picker.paletteData.amber
            duration: picker.speed
            scale: hit.pressed ? 0.9 : hit.containsMouse ? 1.06 : 1
            Behavior on ink { ColorAnimation { duration: Math.min(115,picker.speed) } }
            Behavior on scale { NumberAnimation { duration: Math.min(115,picker.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        }
        NotchLabel {
            x: 39
            height: 26
            width: 57
            opacity: Math.max(0, (picker.details - 0.8) * 5)
            font.pixelSize: 12
            text: picker.current
            paletteData: picker.paletteData
            color: picker.browsing ? picker.paletteData.bg : picker.paletteData.fg
        }
        NotchHit {
            id: hit
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            Accessible.name: "Layout · " + picker.current
            Accessible.role: Accessible.Button
            Accessible.onPressAction: picker.choose("")
            onClicked: event => picker.choose(event.button === Qt.RightButton ? "previous" : "")
        }
    }
    Repeater {
        model: picker.others.length
        Item {
            id: option
            required property int index
            readonly property string title: picker.others[index] || ""
            objectName: "layoutOption" + title
            readonly property real arrival: Math.max(0, Math.min(1, (picker.progress - index * 0.14) / 0.72))
            width: picker.slot
            height: 36
            x: picker.reverse ? picker.offset - (index+1)*width : picker.restingWidth + index*width
            opacity: arrival
            visible: opacity > 0
            enabled: picker.browsing && picker.progress > 0.82
            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 3
                height: 26
                radius: 13
                color: area.containsMouse ? picker.paletteData.line : "transparent"
                Behavior on color { ColorAnimation { duration: Math.min(90,picker.speed) } }
                scale: area.pressed ? 0.92 : 1
                Behavior on scale { NumberAnimation { duration: Math.min(90,picker.speed) } }
                TileMap {
                    width: 18
                    height: 14
                    x: picker.slot === 34 ? 7 : 9
                    y: 6
                    scale: 0.76 + 0.24 * option.arrival
                    layout: option.title.toLowerCase()
                    ink: area.containsMouse ? picker.paletteData.amber : picker.paletteData.soft
                }
                NotchLabel {
                    visible: picker.slot > 34
                    x: 34
                    height: 26
                    width: 57
                    paletteData: picker.paletteData
                    text: option.title
                    font.pixelSize: 12
                }
            }
            NotchHit {
                id: area
                onEntered: picker.hoveredIndex = option.index
                onExited: if (picker.hoveredIndex === option.index) picker.hoveredIndex = -1
                Accessible.name: option.title
                Accessible.role: Accessible.Button
                Accessible.onPressAction: picker.choose(option.title.toLowerCase())
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => picker.choose(e.button === Qt.RightButton ? "previous" : option.title.toLowerCase())
            }
        }
    }
    NotchLabel {
        visible: picker.showName && opacity > 0
        opacity: Math.max(0, (picker.progress - 0.72) / 0.28)
        paletteData: picker.paletteData
        x: picker.reverse ? picker.offset - picker.extension : picker.restingWidth + picker.slot * picker.others.length + 5
        width: 61
        height: 36
        font.pixelSize: 12
        text: picker.preview || picker.current
    }
}
