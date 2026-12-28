pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

Item {
    id: dashboard
    required property var controller
    readonly property var p: controller.p
    readonly property var stats: controller.stats
    readonly property int gutter: 12
    readonly property int leftWidth: Math.round((width - gutter) * 0.515)
    property real edgeInset: 0
    readonly property real headingReveal: Motion.fade(controller.foldProgress, 0.62, 0.96)
    readonly property real cardsReveal: Motion.fade(controller.reveal, 0.26, 0.72)
    readonly property real detailsReveal: Motion.fade(controller.reveal, 0.40, 0.84)
        * (1 - Motion.fade(edgeInset, 10, 26))
    readonly property string city: (controller.prefs.weatherCity || "Off").split("|")[0].split(",")[0]
    readonly property bool hasWeather: controller.weather.includes("°")
    readonly property int uptime: stats.uptime ?? -1
    readonly property date now: controller.now
    readonly property bool twelveHour: !!controller.prefs.hour12
    readonly property string hours: twelveHour ? Qt.formatTime(now, "hh AP").split(" ")[0] : Qt.formatTime(now, "HH")

    function openSettings(section) {
        controller.open(-1);
        controller.settingsRequested(section);
    }
    function timeText(seconds) {
        return Math.floor(seconds / 60) + ":" + String(Math.floor(seconds % 60)).padStart(2, "0");
    }

    component Label: NotchLabel {
        paletteData: dashboard.p
        font.family: "Inter"
        font.weight: Font.Medium
    }
    component Instrument: Rectangle {
        color: dashboard.p.panel
        radius: 18
        opacity: dashboard.cardsReveal
        transform: Translate { y: -8 * (1 - dashboard.cardsReveal) }
    }
    component Hairline: Rectangle {
        height: 1
        color: Qt.alpha(dashboard.p.line, 0.7)
    }
    component Action: NotchButton {
        motionTime: dashboard.controller.motionTime
        paletteData: dashboard.p
        radius: 9
    }

    AmbarHorizon {
        id: masthead
        objectName: "timeLandscape"
        width: parent.width
        height: 132
        paletteData: dashboard.p
        now: dashboard.now
    }
    Label {
        x: 20 + dashboard.edgeInset; y: 14; height: 24
        opacity: dashboard.headingReveal
        text: Qt.locale().toString(dashboard.now, "dddd, d MMMM")
        font.pixelSize: 14
        font.weight: Font.DemiBold
        color: dashboard.p.fg
    }
    Row {
        x: 16 + dashboard.edgeInset; y: 34
        opacity: dashboard.headingReveal
        spacing: 3
        Label {
            text: dashboard.hours
            height: 82
            font.family: "Clarity City"
            font.pixelSize: 72
            font.weight: Font.Bold
            font.letterSpacing: -5
            font.features: ({"tnum": 1})
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: 2
                Rectangle {
                    width: 6; height: 6; radius: 3
                    color: dashboard.p.amber
                }
            }
        }
        Label {
            text: Qt.formatTime(dashboard.now, "mm")
            height: 82
            font.family: "Clarity City"
            font.pixelSize: 72
            font.weight: Font.Light
            font.letterSpacing: -4
            font.features: ({"tnum": 1})
            color: dashboard.p.peach
        }
        Label {
            visible: !!text
            text: [
                dashboard.controller.prefs.seconds ? Qt.formatTime(dashboard.now, "ss") : "",
                dashboard.twelveHour ? Qt.formatTime(dashboard.now, "AP") : ""
            ].filter(Boolean).join("\n")
            y: 31
            height: 42
            font.family: "JetBrains Mono"
            font.pixelSize: 13
            color: dashboard.p.fg
        }
    }
    Rectangle {
        id: localWeather
        opacity: dashboard.headingReveal
        objectName: "weatherSettings"
        anchors.right: parent.right
        anchors.rightMargin: 12 + dashboard.edgeInset
        y: 24
        width: 153; height: 82; radius: 15
        color: weatherHit.containsMouse || activeFocus ? Qt.alpha(dashboard.p.peach, 0.17) : "transparent"
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Weather settings")
        Accessible.onPressAction: dashboard.openSettings(16)
        Keys.onReturnPressed: dashboard.openSettings(16)
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 10; spacing: 8
            Emblem {
                anchors.verticalCenter: parent.verticalCenter
                symbol: "cloud-sun"
                color: dashboard.p.peach
                font.pixelSize: 25
            }
            Label {
                height: 33
                font.pixelSize: dashboard.hasWeather ? 26 : 16
                text: dashboard.hasWeather ? dashboard.controller.weather.split("°")[0] + "°" : qsTr("Weather")
            }
        }
        Label {
            x: 4; y: 44; height: 24
            width: parent.width - x - 12
            horizontalAlignment: Text.AlignRight
            font.pixelSize: 13
            color: dashboard.p.soft
            text: dashboard.hasWeather ? dashboard.controller.weather.split("°")[1].trim()
                : dashboard.city === "Off" ? qsTr("Set location") : dashboard.city
        }
        NotchHit {
            id: weatherHit
            onClicked: dashboard.openSettings(16)
        }
    }

    Instrument {
        id: dates
        x: 0; y: masthead.height + dashboard.gutter
        width: dashboard.leftWidth
        height: dashboard.height - y - 58
        Agenda {
            objectName: "calendarContent"
            opacity: dashboard.detailsReveal
            x: 14; y: 12
            width: parent.width - 28
            height: parent.height - 24
            compact: true
            compactNotes: true
            animateOnShow: false
            effect: dashboard.controller.prefs.calendarEffect || "cascade"
            speed: dashboard.controller.motionTime
            p: dashboard.p
            bridge: dashboard.controller.bridge
        }
    }

    Item {
        id: foot
        opacity: Motion.fade(dashboard.controller.reveal, 0.84, 1)
        y: dates.y + dates.height + 10
        width: parent.width; height: 48
        Emblem {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            symbol: "bloom"
            font.pixelSize: 28
            color: dashboard.p.amber
        }
        Label {
            x: 48; y: 3; height: 21; width: 158
            text: dashboard.controller.identity || "Ambar"
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Label {
            x: 48; y: 23; height: 20; width: 158
            text: dashboard.uptime < 0 ? "Hyprland"
                : qsTr("Up %1h %2m").arg(Math.floor(dashboard.uptime / 60)).arg(dashboard.uptime % 60)
            color: dashboard.p.dim
            font.pixelSize: 12
        }
        Row {
            id: metrics
            x: 216
            anchors.verticalCenter: parent.verticalCenter
            height: 35
            spacing: 14
            Repeater {
                model: [
                    ["cpu", "CPU", dashboard.stats.cpu ?? -1],
                    ["memory-stick", "RAM", dashboard.memory()],
                    ["hard-drive", "Disk", dashboard.stats.diskPercent ?? -1]
                ]
                Item {
                    id: metric
                    required property var modelData
                    width: 87; height: metrics.height
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData[1] + " " + value.text
                    Emblem {
                        height: 24
                        symbol: metric.modelData[0]
                        color: dashboard.p.amber
                        font.pixelSize: 15
                    }
                    Label {
                        x: 20; height: 24
                        text: metric.modelData[1]
                        color: dashboard.p.dim
                        font.pixelSize: 11
                    }
                    Label {
                        id: value
                        anchors.right: parent.right
                        height: 24
                        font.pixelSize: 12
                        text: metric.modelData[2] < 0 ? "—" : metric.modelData[2] + "%"
                    }
                    Rectangle {
                        y: 28; width: parent.width; height: 3; radius: 1.5
                        color: dashboard.p.line
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, metric.modelData[2] / 100))
                            height: parent.height; radius: 1.5
                            color: dashboard.p.amber
                        }
                    }
                }
            }
        }
        Row {
            objectName: "overviewActions"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Action {
                objectName: "dashboardApps"
                glyph: "layout-dashboard"; width: 38; height: 38
                Accessible.name: qsTr("Applications")
                onPressed: dashboard.controller.open(7)
            }
            Action {
                objectName: "settingsButton"
                glyph: "settings"; width: 38; height: 38
                Accessible.name: qsTr("Ambar Settings")
                onPressed: dashboard.openSettings(0)
            }
            Action {
                objectName: "powerButton"
                glyph: "power"; width: 38; height: 38
                Accessible.name: qsTr("Session actions")
                onPressed: dashboard.controller.open(9)
            }
            Action {
                glyph: "x"; width: 38; height: 38
                flat: true
                Accessible.name: qsTr("Close")
                onPressed: dashboard.controller.open(-1)
            }
        }
    }

    Instrument {
        id: audio
        x: dates.width + dashboard.gutter
        y: dates.y
        width: dashboard.width - x
        height: dates.height

        Item {
            id: player
            objectName: "playerContent"
            opacity: dashboard.detailsReveal
            x: 16; y: 16; width: parent.width - 32
            height: channels.y - y - 8
            readonly property bool loaded: dashboard.controller.hasPlayer
            Rectangle {
                id: cover
                width: 82; height: 82; radius: 41
                color: dashboard.p.deep
                border.width: 1
                border.color: dashboard.p.line
                Repeater {
                    model: 7
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: 73 - index * 5
                        height: width; radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(dashboard.p.peach, index % 2 ? 0.08 : 0.18)
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 34; height: 34; radius: 17
                    color: dashboard.p.amber
                    Rectangle {
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: dashboard.p.deep
                    }
                }
                Rectangle {
                    x: 62; y: 6; width: 3; height: 32; radius: 1.5
                    rotation: 29
                    color: dashboard.p.peach
                }
                Image {
                    anchors.fill: parent
                    source: dashboard.visible ? dashboard.controller.cover : ""
                    sourceSize: Qt.size(164, 164)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
            }
            Label {
                x: 99; y: 3; height: 18
                width: parent.width - x
                color: dashboard.p.amber
                font.pixelSize: 11; font.weight: Font.DemiBold
                font.letterSpacing: 1.3
                text: dashboard.controller.playing ? qsTr("NOW PLAYING") : player.loaded ? qsTr("PAUSED") : qsTr("MUSIC")
            }
            Label {
                x: 99; y: 22; height: 30
                width: parent.width - x
                font.pixelSize: 18; font.weight: Font.DemiBold
                text: dashboard.controller.song || (player.loaded ? qsTr("Media player") : qsTr("Nothing playing"))
            }
            Label {
                x: 99; y: 52; height: 24
                width: parent.width - x
                color: dashboard.p.dim
                font.pixelSize: 13
                text: player.loaded ? dashboard.controller.artist : qsTr("Choose an app")
            }
            Rectangle {
                id: progress
                y: 96; width: parent.width; height: 4; radius: 2
                visible: dashboard.controller.duration > 0
                color: dashboard.p.line
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, dashboard.controller.position / Math.max(1, dashboard.controller.duration)))
                    height: parent.height; radius: 2
                    color: dashboard.p.amber
                }
                NotchHit {
                    anchors.topMargin: -5
                    anchors.bottomMargin: -6
                    objectName: "seekTrack"
                    enabled: dashboard.controller.duration > 0 && dashboard.controller.canSeek
                    onClicked: event => dashboard.controller.media("seek",
                        Math.max(0, Math.min(1, event.x / progress.width)) * dashboard.controller.duration)
                }
            }
            Label {
                y: 112; height: 34
                color: dashboard.p.dim
                font.pixelSize: 11
                font.family: "JetBrains Mono"
                visible: dashboard.controller.duration > 0
                text: dashboard.timeText(dashboard.controller.position)
            }
            Label {
                anchors.right: parent.right; y: 112; height: 34
                color: dashboard.p.dim
                font.pixelSize: 11
                font.family: "JetBrains Mono"
                visible: dashboard.controller.duration > 0
                text: dashboard.timeText(dashboard.controller.duration)
            }
            Row {
                objectName: "transport"
                anchors.horizontalCenter: parent.horizontalCenter
                y: !brightness.visible && !progress.visible ? 127 : 111
                spacing: 12
                Action {
                    flat: true; width: 36; height: 37
                    objectName: "previousTrack"
                    enabled: player.loaded && dashboard.controller.canPrevious
                    opacity: enabled ? 1 : 0.4
                    glyph: "skip-back"; Accessible.name: qsTr("Previous track")
                    onPressed: dashboard.controller.media("prev", 0)
                }
                Action {
                    primary: true; width: 60; height: 37; radius: 18
                    objectName: "playOrLaunch"
                    enabled: !player.loaded || dashboard.controller.canToggle
                    opacity: enabled ? 1 : 0.4
                    glyph: !player.loaded ? "music" : dashboard.controller.playing ? "pause" : "play"
                    Accessible.name: !player.loaded ? qsTr("Choose an app") : dashboard.controller.playing ? qsTr("Pause") : qsTr("Play")
                    onPressed: player.loaded ? dashboard.controller.media("play", 0) : dashboard.controller.open(7)
                }
                Action {
                    flat: true; width: 36; height: 37
                    objectName: "nextTrack"
                    enabled: player.loaded && dashboard.controller.canNext
                    opacity: enabled ? 1 : 0.4
                    glyph: "skip-forward"; Accessible.name: qsTr("Next track")
                    onPressed: dashboard.controller.media("next", 0)
                }
            }
        }
        Column {
            id: channels
            opacity: dashboard.detailsReveal
            x: 16; width: parent.width - 32
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 11
            spacing: 7
            Hairline { width: parent.width; visible: !brightness.visible }
            Row {
                width: parent.width
                spacing: 6
                LevelControl {
                    objectName: "notchVolume"
                    p: dashboard.p
                    symbol: dashboard.controller.audioIcon
                    width: parent.width - 39; height: 34
                    enabled: dashboard.controller.volume >= 0
                    value: dashboard.controller.muted ? 0 : Math.max(0, dashboard.controller.volume)
                    label: qsTr("Volume")
                    onAdjustingChanged: dashboard.controller.levelAdjustment("volume", adjusting)
                    onSetTo: percent => dashboard.controller.invoke("volume", String(percent))
                }
                Action {
                    Accessible.name: dashboard.controller.muted ? qsTr("Unmute") : qsTr("Mute")
                    glyph: dashboard.controller.muted ? "volume-2" : "volume-x"
                    width: 33; height: 34; iconSize: 15
                    enabled: dashboard.controller.volume >= 0
                    onPressed: dashboard.controller.invoke("mute", "")
                }
            }
            LevelControl {
                id: brightness
                objectName: "notchBrightness"
                p: dashboard.p
                visible: (dashboard.stats.light ?? -1) >= 0
                width: parent.width; height: 34
                symbol: "sun"
                minimum: 3
                value: Math.max(minimum, dashboard.stats.light ?? -1)
                label: qsTr("Brightness")
                onAdjustingChanged: dashboard.controller.levelAdjustment("light", adjusting)
                onSetTo: percent => dashboard.controller.invoke("light", String(percent))
            }
        }
    }

    function memory() {
        const used = parseFloat(stats.ram), total = parseFloat(stats.total);
        return Number.isFinite(used) && total > 0 ? Math.round(100 * used / total) : -1;
    }
}
