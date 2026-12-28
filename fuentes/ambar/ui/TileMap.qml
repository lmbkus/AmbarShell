pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: map
    property string layout: "grid"
    property color ink: "#f8808a"
    property color paper: "#1d1010"
    property color textInk: "#fff1ed"
    property color edge: ink
    property color inactive: Qt.alpha(textInk,0.16)
    property bool detailed: false
    property bool shadows: false
    property int duration: 0
    property real gap: 2
    property real rounding: 1.2
    property int stroke: 1
    property int focusTile: 0
    property string clock: "19:47"
    property string motion: "glide"
    property bool soft: false
    property bool interactive: false
    property bool started: false
    property real entrance: 1
    readonly property int speed: started ? duration : 0
    readonly property bool spring: motion === "spring"
    readonly property bool solo: layout === "monocle"
    Component.onCompleted: started = true
    function box(i) {
        if (solo) return [0,0,1,1];
        if (layout === "master") return i === 0 ? [0,0,0.5,1] : [0.5,(i-1)/3,0.5,1/3];
        if (layout === "dwindle") return [[0,0,0.5,1],[0.5,0,0.5,0.5],[0.5,0.5,0.25,0.5],[0.75,0.5,0.25,0.5]][i];
        return [i%2/2,Math.floor(i/2)/2,0.5,0.5];
    }
    function replay() {
        intro.stop();
        entrance = 1;
        if (duration && motion !== "off") intro.restart();
    }
    NumberAnimation {
        id: intro; target: map; property: "entrance"; from: 0; to: 1
        duration: map.duration
        easing.type: map.spring ? Easing.OutBack : Easing.OutCubic
        easing.overshoot: 1.3
    }
    component Morph: NumberAnimation {
        duration: map.speed
        easing.type: map.spring ? Easing.OutBack : Easing.OutCubic
        easing.overshoot: 0.8
    }
    Repeater {
        model: 4
        Rectangle {
            id: tile
            required property int index
            readonly property var rect: map.box(index)
            readonly property bool focused: map.focusTile === index
            objectName: "tile"+index
            x: Math.round(rect[0]*(map.width+map.gap))
            y: Math.round(rect[1]*(map.height+map.gap))
            width: Math.max(1,Math.round((rect[0]+rect[2])*(map.width+map.gap))-Math.round(rect[0]*(map.width+map.gap))-map.gap)
            height: Math.max(1,Math.round((rect[1]+rect[3])*(map.height+map.gap))-Math.round(rect[1]*(map.height+map.gap))-map.gap)
            radius: Math.min(map.rounding,width/2,height/2)
            z: focused ? 2 : 0
            color: map.detailed ? Qt.alpha(map.paper,map.soft ? 0.98 : 0.89) : Qt.alpha(map.ink,focused ? 1 : 0.72)
            border.width: map.detailed ? map.stroke : 0
            border.color: focused ? map.edge : map.inactive
            opacity: map.solo && !focused ? 0 : 1
            visible: opacity > 0
            scale: (1-(map.motion==="zoom" ? 0.22 : map.spring ? 0.13 : 0.05)*(1-map.entrance))
            transform: Translate {
                y: (map.motion==="glide" ? 12*(1-map.entrance) : 0)
            }
            Behavior on x { Morph {} }
            Behavior on y { Morph {} }
            Behavior on width { Morph {} }
            Behavior on height { Morph {} }
            Behavior on radius { Morph {} }
            Behavior on opacity { NumberAnimation { duration: map.speed * 0.6 } }
            Behavior on border.color { ColorAnimation { duration: Math.min(map.speed,135) } }
            Loader {
                active: map.detailed
                anchors.fill: parent
                sourceComponent: Item {
                    Rectangle {
                        visible: map.shadows
                        z: -1; y: 3; width: parent.width; height: parent.height
                        color: "transparent"; border.width: 2; border.color: "#31000000"; radius: tile.radius
                    }
                    Row {
                        visible: parent.height > 50 && parent.width > 78
                        x: 12; y: 10; spacing: 4
                        Repeater {
                            model: 3
                            Rectangle {
                                required property int index
                                width: 4; height: 4; radius: 2
                                color: index === 0 ? map.ink : Qt.alpha(map.textInk,0.26)
                            }
                        }
                    }
                    Item {
                        anchors.centerIn: parent
                        width: Math.min(144,parent.width*0.74)
                        height: Math.min(43,parent.height*0.58)
                        visible: tile.index === 0
                        Column {
                            anchors.centerIn: parent
                            spacing: 4
                            width: parent.width
                            Repeater {
                                model: [0.79,0.55,0.94,0.64,0.32]
                                Row {
                                    id: codeRow
                                    required property real modelData
                                    required property int index
                                    visible: index < Math.max(1,Math.floor(parent.parent.height/7))
                                    x: index===1 || index===2 ? parent.width*0.12 : 0
                                    spacing: 4
                                    Rectangle { width: parent.parent.width*0.18; height: 3; radius: 2; color: map.ink; opacity: codeRow.index%2 ? 0.55 : 0.97 }
                                    Rectangle { width: parent.parent.width*(codeRow.modelData-0.24); height: 3; radius: 2; color: map.textInk; opacity: 0.45 }
                                }
                            }
                        }
                    }
                    Text {
                        anchors.centerIn: parent; visible: tile.index === 1
                        font.family: "Inter"; font.weight: Font.Medium; font.letterSpacing: -0.6
                        font.pixelSize: Math.max(9,Math.min(30,parent.height*0.42,parent.width*0.20))
                        color: map.textInk
                        text: map.clock.split(" ")[0].slice(0,5)
                    }
                    Row {
                        id: meter
                        visible: tile.index === 2
                        anchors.centerIn: parent; spacing: 2
                        readonly property real unit: Math.max(1,Math.min(5,(parent.width*0.84-38)/20))
                        readonly property real peak: Math.min(36,parent.height*0.65)
                        Repeater {
                            model: [0.2,0.42,0.31,0.76,0.53,0.95,0.87,0.46,0.69,0.36,0.29,0.64,0.81,0.54,1,0.77,0.49,0.63,0.28,0.16]
                            Rectangle {
                                required property real modelData
                                width: meter.unit; radius: 3
                                height: Math.max(2,meter.peak*modelData)
                                anchors.verticalCenter: parent.verticalCenter
                                color: map.ink; opacity: 0.47+0.53*modelData
                            }
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        visible: tile.index === 3
                        spacing: Math.min(parent.width*0.05,13)
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                width: Math.min(25,tile.width*0.14,tile.height*0.45); height: width*0.72; radius: 3
                                color: map.ink; opacity: 1-index*0.13
                                Rectangle { width: parent.width*0.52; height: 5; y: -2; radius: 2; color: parent.color }
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: map.interactive
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            map.focusTile = map.solo ? (map.focusTile+1)%4 : tile.index;
                            map.replay();
                        }
                    }
                }
            }
        }
    }
}
