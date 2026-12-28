pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

NotchCapsule {
    id: rail
    required property var desk
    signal layoutEntered()
    signal layoutExited()
    signal requestLayouts()
    objectName: "indicators"
    paletteData: desk.p
    options: desk.prefs
    anchors.right: parent.right
    anchors.rightMargin: inset
    readonly property bool overSelector: layoutHit.containsMouse
    readonly property real selectorCenter: row.x + selector.x + selector.width / 2
    function measure(budget) {
        const narrow = budget < 244;
        const pitch = narrow ? 24 : 29;
        const timeScale = (budget < 120 ? 11 : budget < 140 ? 12 : 14) / 14;
        const seconds = desk.prefs.seconds && budget >= 170 ? secondLabel.implicitWidth : 0;
        const timeWidth = (hours.implicitWidth + seconds + period.implicitWidth) * timeScale;
        const end = Math.ceil(timeWidth) + (budget < 120 ? 9 : narrow ? 14 : 22);
        const layout = budget < 120 ? 23 : narrow ? 27 : 34;
        let available = budget - end - layout - 14;
        function reserve(size) {
            if (size > available) return 0;
            available -= size;
            return size;
        }
        const network = reserve(pitch);
        const sound = desk.volume >= 0 ? reserve(pitch) : 0;
        const battery = desk.bat ? reserve(pitch) : 0;
        const percent = battery && desk.prefs.battery !== false && desk.bat
            ? reserve(Math.ceil(charge.implicitWidth) + 4) : 0;
        const meter = sound ? reserve(40) : 0;
        const ram = desk.prefs.ram !== false && desk.stats.ram
            ? reserve(Math.ceil(memory.implicitWidth) + 27) : 0;
        const day = reserve(Math.ceil(date.implicitWidth) + 20);
        return { layout, network, sound, battery, percent, meter, ram, day, end, pitch, timeScale, seconds,
            width: budget - available };
    }
    readonly property var rest: measure(desk.restRoom)
    readonly property var compact: measure(desk.compactRoom)
    function span(name) {
        return rest[name] + (compact[name] - rest[name]) * desk.foldProgress;
    }
    width: span("width")
    visible: width <= desk.sideRoom + 1

    component Slot: Item {
        required property string segment
        readonly property real fraction: rail.rest[segment] && rail.compact[segment] ? 1
            : width / Math.max(1, rail.rest[segment], rail.compact[segment])
        readonly property real spanWidth: fraction > 0 ? width / fraction : 0
        width: rail.span(segment)
        height: rail.height
        visible: width > 0
        opacity: Motion.fade(fraction, 0.55, 1)
        enabled: opacity > 0.5
        transformOrigin: Item.Left
        scale: fraction
    }

    component Indicator: Slot {
        id: indicator
        required property string glyph
        required property string label
        property real iconWidth: spanWidth
        property color tint: rail.paletteData.fg
        signal pressed(int button)
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: pressed(Qt.LeftButton)
        Emblem {
            x: (indicator.iconWidth - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            symbol: indicator.glyph
            color: pointer.containsMouse ? rail.paletteData.amber : indicator.tint
            font.pixelSize: 17
        }
        NotchHit {
            id: pointer
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: ev => indicator.pressed(ev.button)
        }
    }

    component TimeLabel: NotchLabel {
        paletteData: rail.paletteData
        color: rail.paletteData.deep
        font.pixelSize: 14
        font.weight: Font.Bold
        font.features: ({"tnum": 1})
        Accessible.ignored: true
    }

    Row {
        id: row
        x: 5
        height: rail.height
        Rectangle {
            id: selector
            objectName: "layoutSwitch"
            width: rail.span("layout")
            height: 26; y: 5
            radius: Math.min(9, rail.radius)
            color: rail.desk.layoutExpanded ? rail.paletteData.amber : rail.paletteData.panel
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Layout · %1").arg(rail.desk.layoutName)
            Accessible.onPressAction: rail.requestLayouts()
            TileMap {
                objectName: "layoutGlyph"
                anchors.centerIn: parent
                width: 15; height: 14
                layout: rail.desk.layoutName.toLowerCase()
                ink: rail.desk.layoutExpanded ? rail.paletteData.ink : rail.paletteData.amber
            }
            NotchHit {
                id: layoutHit
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onEntered: rail.layoutEntered()
                onExited: rail.layoutExited()
                onClicked: ev => {
                    if (ev.button === Qt.RightButton) {
                        rail.desk.closeLayouts();
                        rail.desk.invoke("layout", "previous");
                    } else rail.requestLayouts();
                }
            }
        }
        Item { width: 3; height: 1 }
        Indicator {
            objectName: "networkIndicator"
            segment: "network"
            glyph: rail.desk.netIcon
            label: qsTr("Network and notifications")
            onPressed: button => button === Qt.RightButton ? rail.desk.launch("privacy") : rail.desk.toggle(4)
        }
        Item {
            objectName: "audioIndicator"
            width: speaker.width + level.width
            height: rail.height
            visible: width > 0
            enabled: speaker.opacity > 0.5
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Volume %1%").arg(rail.desk.volume)
            Accessible.onPressAction: rail.desk.toggle(0)
            Slot {
                id: speaker
                segment: "sound"
                Emblem {
                    x: (speaker.spanWidth - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    symbol: rail.desk.audioIcon
                    font.pixelSize: 17
                    color: audioHit.containsMouse ? rail.paletteData.amber : rail.paletteData.fg
                }
            }
            Slot {
                id: level
                segment: "meter"
                x: speaker.width
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Repeater {
                        model: 9
                        Rectangle {
                            required property int index
                            width: 2; height: 12; radius: 1
                            color: !rail.desk.silent && index < Math.ceil(rail.desk.volume * 0.09)
                                ? rail.paletteData.amber : rail.paletteData.line
                        }
                    }
                }
            }
            NotchHit {
                id: audioHit
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: ev => ev.button === Qt.RightButton ? rail.desk.invoke("mute", "") : rail.desk.toggle(0)
                onWheel: ev => rail.desk.invoke(ev.angleDelta.y > 0 ? "up" : "down", "")
            }
        }
        Indicator {
            segment: "ram"
            iconWidth: rail.span("pitch")
            glyph: "memory-stick"
            label: qsTr("Memory usage")
            onPressed: rail.desk.launch("monitor")
            NotchLabel {
                id: memory
                paletteData: rail.paletteData
                x: 25; height: rail.height
                text: rail.desk.stats.ram || ""
                font.pixelSize: 12
            }
        }
        Item {
            objectName: "batteryIndicator"
            width: power.width + percent.width
            height: rail.height
            visible: width > 0
            Accessible.role: Accessible.StaticText
            Accessible.name: rail.desk.bat || qsTr("Power")
            Slot {
                id: power
                segment: "battery"
                Emblem {
                    x: (power.spanWidth - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    symbol: rail.desk.batIcon
                    font.pixelSize: 17
                    color: rail.desk.stats.pct >= 0 && rail.desk.stats.pct < 18 ? rail.paletteData.coral : rail.paletteData.fg
                }
            }
            Slot {
                id: percent
                segment: "percent"
                x: power.width
                NotchLabel {
                    id: charge
                    x: -1
                    height: rail.height
                    paletteData: rail.paletteData
                    text: rail.desk.bat
                    font.pixelSize: 12
                }
            }
        }
        Slot {
            id: day
            segment: "day"
            NotchLabel {
                id: date
                x: (day.spanWidth - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                paletteData: rail.paletteData
                color: rail.paletteData.soft
                text: Qt.locale().toString(rail.desk.now, "ddd  d")
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            NotchHit { onClicked: rail.desk.toggle(0) }
        }
        Item { width: 2; height: 1 }
        Rectangle {
            width: rail.span("end")
            height: 28; y: 4
            radius: Math.min(rail.radius, 10)
            color: timeHit.containsMouse ? rail.paletteData.fg : rail.paletteData.peach
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Calendar · %1").arg(clock.text)
            Accessible.onPressAction: rail.desk.toggle(0)
            Item {
                id: clock
                objectName: "barClock"
                anchors.centerIn: parent
                width: hours.implicitWidth + seconds.width + period.implicitWidth
                height: hours.implicitHeight
                scale: rail.span("timeScale")
                readonly property string formatted: Qt.locale("en_US").toString(
                    rail.desk.now, rail.desk.prefs.hour12 ? "h:mm AP" : "HH:mm")
                readonly property string text: hours.text + (seconds.opacity > 0.5 ? secondLabel.text : "") + period.text
                TimeLabel {
                    id: hours
                    text: clock.formatted.split(" ")[0]
                }
                Slot {
                    id: seconds
                    segment: "seconds"
                    x: hours.implicitWidth
                    height: parent.height
                    TimeLabel {
                        id: secondLabel
                        text: Qt.locale("en_US").toString(rail.desk.now, ":ss")
                    }
                }
                TimeLabel {
                    id: period
                    x: seconds.x + seconds.width
                    text: clock.formatted.slice(hours.text.length)
                }
            }
            NotchHit { id: timeHit; onClicked: rail.desk.toggle(0) }
        }
    }
}
