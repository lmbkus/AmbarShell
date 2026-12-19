pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: ui
    property var original: ({})
    property var defaults: ({})
    property var draft: original
    property var stats: ({})
    property string timeLabel: "19:47"
    property int section: 0
    property bool saving: false
    property string errorText: ""
    readonly property bool dirty: Object.keys(defaults).some(k => draft[k] !== original[k])
    readonly property string selected: draft.palette || "auto"
    readonly property var catalog: stats.palettes || ({})
    readonly property var base: (selected === "auto" ? stats.wallColors : catalog[selected]?.colors) || stats.theme || ({
            bg: "#191615",
            panel: "#312823",
            fg: "#ffedd5",
            soft: "#edcfaf",
            line: "#514039",
            amber: "#ffb460"
        })
    readonly property color accent: !draft.accent || draft.accent === "auto" ? base.amber : draft.accent
    readonly property color muted: Qt.alpha(base.fg, 0.68)
    readonly property color stroke: Qt.alpha(base.fg, 0.105)
    readonly property var pages: ["Appearance", "Bar & clock", "Notch", "Motion & power", "Windows", "Notifications", "Recording", "Palettes", "Details"]
    readonly property var icons: ["󰏘", "󰅐", "󰍹", "󰓅", "", "󰂚", "󰕧", "󰸌", "󰒓"]
    readonly property var subtitles: ["Personalize the shell around your wallpaper.", "Choose what stays in view at a glance.", "Set the first page and control the closed notch.", "Balance animation and battery life.", "Set how windows and workspaces move. Changes apply on save.", "Manage the right panel and popups.", "Screen  ·  Super + Shift + R       Voice  ·  Super + Alt + V", "Preview colors on the bar. Save to apply them to your apps.", "Pick a swatch or enter #RRGGBB. A follows the palette."]
    readonly property var choices: [
        [
            ["accent", "Accent color", "Palette or a fixed color", ["auto", "#ffb460", "#ff8e7a", "#f3a5d6", "#baaffe", "#8ac5ff", "#82dbc3"], ["Auto", "Amber", "Coral", "Rose", "Lilac", "Sky", "Mint"]],
            ["shape", "Bar corners", "Shape of the side panels", [18, 10, 4], ["Round", "Soft", "Square"]],
            ["opacity", "Bar opacity", "Background of both panels", [80, 90, 100], ["80%", "90%", "100%"]]
        ],
        [
            ["hour12", "Clock format", "Time inside the notch", [false, true], ["24 h", "12 h"]],
            ["seconds", "Show seconds", "Updates the clock every second"],
            ["username", "Username", "Next to the skyline on wide screens"],
            ["ram", "Memory usage", "Show RAM on wide screens"],
            ["address", "IP address and prefix", "Bar only. Super + U also masks System."],
            ["battery", "Battery percentage", "Keep the icon when the number is hidden"]
        ],
        [
            ["first", "Start page", "When opening from the clock or Super + Shift + A", [0, 1, 2, 3, 4], ["Overview", "Player", "Wallpapers", "System", "Inbox"]],
            ["track", "Track title", "Show the playing track next to the clock"],
            ["feedback", "Volume and brightness", "How long the indicator stays visible", [0, 800, 1350, 2200], ["Off", "Short", "Normal", "Long"]]
        ],
        [
            ["motion", "Notch animation", "Opening and closing speed", [0, 220, 360, 520], ["Off", "Fast", "Normal", "Slow"]],
            ["wallMotion", "Wallpaper reveal", "Transition between wallpapers", [0, 400, 780], ["Off", "Fast", "Smooth"]],
            ["pulse", "Music animation", "Animate the bars during playback"],
            ["poll", "Status refresh", "Sampling interval with the notch closed", [8, 15, 30], ["8 s", "15 s", "30 s"]]
        ],
        [
            ["windows", "Window motion", "Opening and closing", ["glide", "spring", "off"], ["Glide", "Spring", "Off"]],
            ["spaces", "Workspace motion", "Switching desktops", ["slide", "fade", "vertical", "off"], ["Slide", "Fade", "Vertical", "Off"]],
            ["corners", "Corner radius", "Application windows", [0, 8, 15, 22], ["0 px", "8 px", "15 px", "22 px"]],
            ["border", "Border width", "Around tiled windows", [0, 1, 2, 3], ["Off", "1 px", "2 px", "3 px"]],
            ["blur", "Background blur", "Soften translucent surfaces"]
        ],
        [
            ["drawerFilter", "Open on", "Default notification filter", [0, 1, 2], ["All", "Active", "Recent"]],
            ["drawerSpeed", "Panel motion", "Slide from the right", [0, 190, 320], ["Off", "Fast", "Smooth"]],
            ["timeout", "Popup duration", "Normal priority alerts", [3000, 5000, 8000], ["3 s", "5 s", "8 s"]],
            ["stack", "Visible popups", "Top right corner", [1, 2, 3], ["1", "2", "3"]],
            ["preview", "Show message body", "Keep titles visible when previews are off"]
        ],
        [
            ["fps", "Frame rate", "Frames per second", [15, 24, 30, 60], ["15", "24", "30", "60"]],
            ["quality", "Video quality", "Higher quality uses more space", [28, 23, 18], ["Small", "Balanced", "High"]],
            ["encoder", "Encoding speed", "Fastest uses the least CPU", ["ultrafast", "superfast", "veryfast"], ["Fastest", "Faster", "Fast"]],
            ["container", "Video format", "Saved in Videos/Recordings", ["mkv", "mp4"], ["MKV", "MP4"]],
            ["voiceFormat", "Voice notes", "Lossless or compact · Music/Voice Notes", ["flac", "opus"], ["FLAC", "Opus"]]
        ],
        [], []
    ]
    signal commit(var values)
    signal cancel
    function setOption(key, value) {
        if (saving)
            return;
        let next = Object.assign({}, draft);
        next[key] = value;
        draft = next;
    }
    function choosePalette(name) {
        if (!saving)
            draft = Object.assign({}, draft, { palette: name, accent: "auto" });
    }
    function save() {
        if (saving || !dirty)
            return;
        commit(draft);
    }
    property bool ready: false
    Component.onCompleted: {
        ready = true;
        forceActiveFocus();
    }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape && !saving)
            ui.cancel();
        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_S)
            save();
        else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9)
            section = e.key - Qt.Key_1;
        else
            return;
        e.accepted = true;
    }
    component Label: Text {
        color: ui.base.fg
        font.family: "Inter"
        font.pixelSize: 14
        font.weight: Font.DemiBold
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component SymbolIcon: Label {
        font.family: "JetBrainsMono Nerd Font"
        color: ui.accent
        font.pixelSize: 18
        font.weight: Font.Normal
        horizontalAlignment: Text.AlignHCenter
    }
    component Click: MouseArea {
        id: tap
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: true
        Keys.onSpacePressed: clicked(null)
        Keys.onReturnPressed: clicked(null)
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: "transparent"
            border.width: tap.activeFocus ? 2 : 0
            border.color: ui.base.fg
        }
    }
    component Action: Rectangle {
        id: btn
        property string title
        property bool primary: false
        signal pressed
        width: 100
        height: 37
        radius: 12
        opacity: enabled ? 1 : 0.45
        color: primary ? (hit.containsMouse ? Qt.lighter(ui.accent, 1.1) : ui.accent) : hit.containsMouse ? ui.base.line : ui.base.panel
        Label {
            anchors.centerIn: parent
            text: btn.title
            color: btn.primary ? ui.base.bg : ui.base.fg
            font.pixelSize: 13
        }
        Click {
            id: hit
            onClicked: btn.pressed()
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 46
        color: "#42000000"
    }
    MouseArea {
        anchors.fill: parent
        onClicked: if (!ui.saving)
            ui.cancel()
    }
    Rectangle {
        id: card
        objectName: "settingsCard"
        anchors.centerIn: parent
        opacity: ui.ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ui.draft.motion === 0 ? 0 : 135
            }
        }
        anchors.verticalCenterOffset: ui.ready ? 14 : 27
        Behavior on anchors.verticalCenterOffset {
            NumberAnimation {
                duration: ui.draft.motion === 0 ? 0 : 185
                easing.type: Easing.OutCubic
            }
        }
        width: 840
        height: 538
        scale: Math.min(1, (ui.width - 24) / width, (ui.height - 84) / height)
        color: ui.base.bg
        radius: 25
        enabled: !ui.saving
        MouseArea {
            anchors.fill: parent
        }
        Rectangle {
            x: 1
            y: 1
            width: 206
            height: parent.height - 2
            topLeftRadius: 24
            bottomLeftRadius: 24
            color: Qt.alpha(ui.base.fg, 0.036)
            Rectangle {
                x: 20
                y: 26
                width: 39
                height: width
                radius: 14
                color: ui.accent
                SymbolIcon {
                    anchors.centerIn: parent
                    text: "󰒓"
                    font.pixelSize: 24
                    color: ui.base.bg
                }
            }
            Label {
                x: 70
                y: 24
                text: "ambar"
                font.pixelSize: 20
                font.bold: true
            }
            Label {
                x: 71
                y: 50
                text: "SETTINGS"
                font.pixelSize: 10
                font.letterSpacing: 1.6
                color: ui.muted
            }
            Column {
                x: 13
                y: 81
                spacing: 3
                Repeater {
                    model: ui.pages
                    Rectangle {
                        id: tab
                        required property int index
                        required property string modelData
                        objectName: "nav" + index
                        property bool current: index === ui.section
                        width: 180
                        height: 39
                        radius: 13
                        color: current ? Qt.alpha(ui.accent, 0.155) : navHit.containsMouse ? ui.stroke : "transparent"
                        SymbolIcon {
                            x: 14
                            width: 21
                            height: 39
                            text: ui.icons[tab.index]
                            color: tab.current ? ui.accent : ui.muted
                        }
                        Label {
                            x: 45
                            height: 39
                            text: tab.modelData
                            font.pixelSize: 13
                            color: tab.current ? ui.accent : ui.base.fg
                        }
                        Click {
                            id: navHit
                            onClicked: ui.section = tab.index
                        }
                    }
                }
            }
            Rectangle {
                x: 18
                y: 462
                width: 170
                height: 1
                color: ui.stroke
            }
            Item {
                x: 14
                y: 476
                width: 176
                height: 41
                Rectangle {
                    anchors.fill: parent
                    radius: 11
                    color: resetMouse.containsMouse ? ui.stroke : "transparent"
                }
                SymbolIcon {
                    x: 13
                    height: 41
                    text: "󰑐"
                    color: ui.muted
                }
                Label {
                    x: 42
                    height: 41
                    text: "Reset defaults"
                    font.pixelSize: 13
                    color: ui.muted
                }
                Click {
                    id: resetMouse
                    objectName: "resetSettings"
                    onClicked: ui.draft = Object.assign({}, ui.defaults)
                }
            }
        }
        Rectangle {
            x: 207
            y: 1
            width: 1
            height: 536
            color: ui.stroke
        }
        Item {
            x: 236
            width: 576
            height: 538
            Label {
                y: 23
                text: ui.pages[ui.section]
                font.pixelSize: 24
                font.bold: true
            }
            Label {
                y: 58
                text: ui.subtitles[ui.section]
                color: ui.muted
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            Rectangle {
                x: 544
                y: 24
                width: 32
                height: 32
                radius: 16
                color: closeMouse.containsMouse ? ui.base.line : ui.base.panel
                SymbolIcon {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.pixelSize: 16
                    color: ui.base.fg
                }
                Click {
                    id: closeMouse
                    onClicked: ui.cancel()
                }
            }
            Item {
                id: hero
                x: 0
                y: 96
                width: 576
                height: 130
                visible: ui.section === 0 || ui.section === 2
                clip: true
                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: hero.visible ? (ui.stats.wall || "") : ""
                    sourceSize.width: 660
                    asynchronous: true
                    cache: false
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "#16000000"
                        }
                        GradientStop {
                            position: 0.9
                            color: "#ac080709"
                        }
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 32
                    height: parent.height + 32
                    radius: 31
                    border.width: 16
                    border.color: ui.base.bg
                    color: "transparent"
                }
                Rectangle {
                    x: 15
                    y: 13
                    width: 111
                    height: 27
                    radius: Math.min(13, ui.draft.shape ?? 18)
                    color: Qt.alpha(ui.base.bg, (ui.draft.opacity ?? 100) / 100)
                    Row {
                        anchors.centerIn: parent
                        spacing: 9
                        Repeater {
                            model: 6
                            Rectangle {
                                required property int index
                                anchors.verticalCenter: parent.verticalCenter
                                width: index === 0 ? 21 : 5
                                height: index === 0 ? 17 : 5
                                radius: 9
                                color: index === 0 ? ui.accent : ui.muted
                                Label {
                                    visible: parent.index === 0
                                    anchors.centerIn: parent
                                    text: "1"
                                    font.pixelSize: 10
                                    color: ui.base.bg
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 158
                    height: 32
                    bottomLeftRadius: 16
                    bottomRightRadius: 16
                    color: ui.base.bg
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        SymbolIcon {
                            height: 30
                            text: "󰥔"
                            font.pixelSize: 14
                        }
                        Label {
                            height: 30
                            text: ui.timeLabel
                            font.pixelSize: 14
                        }
                    }
                }
                Rectangle {
                    x: 467
                    y: 13
                    width: 94
                    height: 27
                    radius: Math.min(13, ui.draft.shape ?? 18)
                    color: Qt.alpha(ui.base.bg, (ui.draft.opacity ?? 100) / 100)
                    Row {
                        anchors.centerIn: parent
                        spacing: 12
                        SymbolIcon {
                            text: ""
                            font.pixelSize: 14
                        }
                        SymbolIcon {
                            text: "󰕾"
                            font.pixelSize: 15
                        }
                        SymbolIcon {
                            text: "󰒓"
                            font.pixelSize: 16
                        }
                    }
                }
                Label {
                    x: 17
                    y: 91
                    width: 398
                    text: ui.stats.name || "Wallpaper"
                    font.pixelSize: 19
                    color: "#fff8eb"
                }
                Row {
                    x: 461
                    y: 98
                    spacing: 7
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 4
                        color: ui.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Label {
                        text: "Live preview"
                        color: "#fff8eb"
                        font.pixelSize: 12
                    }
                }
            }
            Loader {
                active: ui.section === 8
                y: 94
                width: 576
                height: 350
                sourceComponent: Column {
                    Repeater {
                        model: [["focused", "Focused border"], ["gradient", "Gradient end"], ["unfocused", "Inactive border"], ["popup", "Notification title"], ["clockTint", "Clock"], ["spaceTint", "Workspace"], ["launcherTint", "Launcher"]]
                        Item {
                            id: detail
                            required property var modelData
                            required property int index
                            readonly property string keyName: modelData[0]
                            readonly property string value: ui.draft[keyName] || "auto"
                            width: 576
                            height: 50
                            Rectangle {
                                visible: detail.index > 0
                                width: parent.width
                                height: 1
                                color: ui.stroke
                            }
                            Label {
                                width: 142
                                height: parent.height
                                font.pixelSize: 13
                                text: detail.modelData[1]
                            }
                            Rectangle {
                                x: 146
                                anchors.verticalCenter: parent.verticalCenter
                                width: 100
                                height: 30
                                radius: 9
                                color: ui.base.panel
                                border.color: hex.activeFocus ? (hex.valid ? ui.accent : "#ff806c") : ui.stroke
                                Rectangle {
                                    x: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 11
                                    height: 11
                                    radius: 6
                                    color: detail.value === "auto" ? "transparent" : detail.value
                                    border.color: ui.muted
                                }
                                TextInput {
                                    id: hex
                                    objectName: "hex-" + detail.keyName
                                    readonly property bool valid: /^#?[0-9a-fA-F]{6}$/.test(text)
                                    readonly property string displayValue: detail.value === "auto" ? "Auto" : detail.value.toUpperCase()
                                    x: 26
                                    width: 71
                                    height: parent.height
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: "monospace"
                                    font.pixelSize: 12
                                    color: ui.base.fg
                                    selectionColor: ui.accent
                                    selectedTextColor: ui.base.bg
                                    clip: true
                                    selectByMouse: true
                                    activeFocusOnTab: true
                                    maximumLength: 7
                                    text: displayValue
                                    onActiveFocusChanged: {
                                        if (activeFocus) selectAll();
                                        else text = Qt.binding(() => displayValue);
                                    }
                                    onTextEdited: {
                                        if (/^#?[0-9a-fA-F]{6}$/.test(text)) ui.setOption(detail.keyName, "#" + text.replace("#","").toLowerCase());
                                    }
                                    Keys.onEscapePressed: ui.forceActiveFocus()
                                    onAccepted: if (valid) ui.forceActiveFocus()
                                    Keys.onShortcutOverride: e => {
                                        if (e.key >= Qt.Key_0 && e.key <= Qt.Key_9) e.accepted = true;
                                    }
                                }
                            }
                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Repeater {
                                    model: ["auto", "#ffb460", "#ff806c", "#ff92bb", "#bc94ff", "#8baaff", "#6bcfff", "#68debe", "#b9e38a", "#e1c677", "#e0e0e0", "#686779"]
                                    Rectangle {
                                        id: sampleTint
                                        required property string modelData
                                        required property int index
                                        objectName: "detail-" + detail.keyName + "-" + index
                                        width: 25
                                        height: 25
                                        radius: 13
                                        color: "transparent"
                                        border.color: detail.value === modelData ? ui.base.fg : (pickTint.containsMouse ? ui.muted : "transparent")
                                        border.width: 2
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 17
                                            height: 17
                                            radius: 9
                                            color: sampleTint.index === 0 ? ui.stroke : sampleTint.modelData
                                            Label { anchors.centerIn: parent; visible: sampleTint.index === 0; text: "A"; font.pixelSize: 11 }
                                        }
                                        Click {
                                            id: pickTint
                                            onClicked: { ui.forceActiveFocus(); ui.setOption(detail.keyName, sampleTint.modelData); }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Loader {
                active: ui.section === 7
                width: 576
                height: 350
                y: 94
                sourceComponent: Item {
                    id: library
                    readonly property var names: Object.keys(ui.catalog)
                    readonly property var groups: ["Warm", "Coral", "Rose", "Violet", "Blue", "Aqua", "Leaf", "Stone"]
                    property string family: "Warm"
                    Component.onCompleted: family = ui.catalog[ui.selected]?.group || "Warm"

                    Row {
                        spacing: 4
                        Repeater {
                            model: library.groups
                            Rectangle {
                                id: groupTab
                                required property string modelData
                                objectName: "family-" + modelData
                                readonly property bool current: modelData === library.family
                                width: 68.5
                                height: 31
                                radius: 10
                                color: current ? ui.accent : tabHit.containsMouse ? ui.base.line : ui.base.panel
                                Label {
                                    anchors.centerIn: parent
                                    text: groupTab.modelData
                                    font.pixelSize: 12
                                    color: groupTab.current ? ui.base.bg : ui.base.fg
                                }
                                Click {
                                    id: tabHit
                                    onClicked: library.family = groupTab.modelData
                                }
                            }
                        }
                    }
                    Grid {
                        y: 47
                        columns: 4
                        spacing: 8
                        Repeater {
                            model: library.names.filter(name => ui.catalog[name].group === library.family)
                            Rectangle {
                                id: sample
                                required property string modelData
                                objectName: "palette-" + modelData
                                readonly property var ink: ui.catalog[modelData].colors
                                readonly property bool chosen: ui.selected === modelData
                                width: 138
                                height: 106
                                radius: 14
                                color: ink.bg
                                border.width: chosen ? 2 : 1
                                border.color: chosen ? ink.amber : swatchHit.containsMouse ? ink.soft : ink.line
                                Rectangle {
                                    x: 11
                                    y: 11
                                    width: 116
                                    height: 57
                                    radius: 8
                                    color: sample.ink.panel
                                    Row {
                                        x: 9
                                        y: 9
                                        spacing: 3
                                        Repeater {
                                            model: [sample.ink.amber, sample.ink.ember, sample.ink.peach, sample.ink.green, sample.ink.dim]
                                            Rectangle {
                                                required property int index
                                                required property string modelData
                                                width: index === 0 ? 30 : 14
                                                height: 39
                                                radius: 5
                                                color: modelData
                                            }
                                        }
                                    }
                                }
                                Label {
                                    x: 12
                                    y: 70
                                    width: 96
                                    height: 32
                                    text: sample.modelData
                                    color: sample.ink.fg
                                    font.pixelSize: 12
                                }
                                Rectangle {
                                    x: 109
                                    y: 77
                                    width: 17
                                    height: 17
                                    radius: 9
                                    color: sample.chosen ? sample.ink.amber : "transparent"
                                    border.width: 1
                                    border.color: sample.chosen ? sample.ink.amber : sample.ink.muted
                                    SymbolIcon {
                                        visible: sample.chosen
                                        anchors.centerIn: parent
                                        text: "󰄬"
                                        font.pixelSize: 12
                                        color: sample.ink.bg
                                    }
                                }
                                Click {
                                    id: swatchHit
                                    onClicked: ui.choosePalette(sample.modelData)
                                }
                            }
                        }
                    }
                    Rectangle {
                        y: 282
                        width: 576
                        height: 64
                        radius: 14
                        color: wallpaperHit.containsMouse ? ui.base.line : ui.base.panel
                        border.color: ui.selected === "auto" ? ui.accent : "transparent"
                        SymbolIcon {
                            x: 15
                            height: parent.height
                            text: "󰋩"
                            font.pixelSize: 22
                        }
                        Label {
                            x: 52
                            y: 13
                            text: "Follow wallpaper"
                        }
                        Label {
                            x: 52
                            y: 35
                            text: ui.selected === "auto" ? "Automatic colors are selected" : "Selected palette  ·  " + ui.selected
                            color: ui.muted
                            font.weight: Font.Medium
                            font.pixelSize: 12
                        }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 423
                            spacing: 5
                            Repeater {
                                model: ["bg", "amber", "ember", "peach", "green"]
                                Rectangle {
                                    required property string modelData
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: (ui.stats.wallColors || ui.base)[modelData] || ui.accent
                                }
                            }
                        }
                        Click {
                            id: wallpaperHit
                            objectName: "palette-auto"
                            onClicked: ui.choosePalette("auto")
                        }
                    }
                }
            }
            Column {
                id: rows
                width: 576
                y: hero.visible ? 237 : 96
                Repeater {
                    model: ui.choices[ui.section]
                    Item {
                        id: field
                        required property var modelData
                        required property int index
                        readonly property string keyName: modelData[0]
                        readonly property bool swatch: keyName === "accent"
                        readonly property bool wide: keyName === "first"
                        readonly property var values: modelData[3] || []
                        readonly property var labels: modelData[4] || []
                        readonly property var value: ui.draft[keyName]
                        height: ui.section === 1 ? 59 : ui.section === 3 ? 87 : wide ? 92 : ui.section === 2 ? 60 : 71
                        width: 576
                        Rectangle {
                            width: 576
                            height: 1
                            visible: field.index > 0
                            color: ui.stroke
                        }
                        Label {
                            x: 2
                            y: field.wide ? 0 : (parent.height - 39) / 2
                            text: field.modelData[1]
                            font.pixelSize: 14
                        }
                        Label {
                            x: 2
                            y: field.wide ? 20 : (parent.height - 39) / 2 + 22
                            text: field.swatch ? (field.value === "auto" ? (ui.selected === "auto" ? "Follow the wallpaper" : "From " + ui.selected) : field.labels[field.values.indexOf(field.value)] + "  ·  Fixed shell accent") : field.modelData[2]
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: ui.muted
                        }
                        Row {
                            anchors.right: parent.right
                            y: field.wide ? 43 : (parent.height - 34) / 2
                            spacing: field.swatch ? 10 : 4
                            Repeater {
                                model: field.values
                                Rectangle {
                                    id: option
                                    required property var modelData
                                    required property int index
                                    readonly property bool chosen: field.value === modelData
                                    objectName: field.keyName + index
                                    width: field.wide ? 112 : field.swatch ? (index === 0 ? 70 : 34) : field.values.length === 4 ? 73 : 83
                                    height: 34
                                    radius: field.swatch ? 17 : 11
                                    color: field.swatch ? "transparent" : chosen ? ui.accent : choiceHit.containsMouse ? ui.base.line : ui.base.panel
                                    border.width: field.swatch && (chosen || choiceHit.containsMouse) ? 2 : 0
                                    border.color: chosen ? ui.accent : ui.muted
                                    Rectangle {
                                        visible: field.swatch
                                        anchors.centerIn: parent
                                        width: parent.width - 8
                                        height: 26
                                        radius: 13
                                        color: !field.swatch || option.index === 0 ? ui.base.panel : option.modelData
                                        SymbolIcon {
                                            visible: option.chosen && option.index !== 0
                                            anchors.centerIn: parent
                                            text: "󰄬"
                                            color: ui.base.bg
                                            font.pixelSize: 16
                                        }
                                    }
                                    Label {
                                        anchors.centerIn: parent
                                        text: field.labels[option.index]
                                        visible: !field.swatch || option.index === 0
                                        color: !field.swatch && option.chosen ? ui.base.bg : ui.base.fg
                                        font.pixelSize: 12
                                    }
                                    Click {
                                        id: choiceHit
                                        onClicked: ui.setOption(field.keyName, option.modelData)
                                    }
                                }
                            }
                        }
                        Rectangle {
                            id: toggle
                            objectName: "switch_" + field.keyName
                            visible: !field.values.length
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 44
                            height: 25
                            radius: 13
                            color: field.value ? ui.accent : ui.base.line
                            Rectangle {
                                width: 19
                                height: 19
                                radius: 10
                                y: 3
                                x: field.value ? 22 : 3
                                color: field.value ? ui.base.bg : ui.base.fg
                                Behavior on x {
                                    NumberAnimation {
                                        duration: ui.draft.motion === 0 ? 0 : 125
                                    }
                                }
                            }
                            Click {
                                onClicked: ui.setOption(field.keyName, !field.value)
                            }
                        }
                    }
                }
            }
            Rectangle {
                y: 462
                width: 576
                height: 1
                color: ui.stroke
            }
            Label {
                x: 2
                y: 477
                height: 37
                width: 328
                text: ui.errorText || (ui.saving ? "Saving…" : ui.dirty ? "Unsaved changes" : "All changes saved")
                color: ui.errorText || ui.dirty ? ui.accent : ui.muted
                font.pixelSize: 12
            }
            Action {
                x: 331
                y: 477
                title: "Cancel"
                onPressed: ui.cancel()
            }
            Action {
                objectName: "applyButton"
                x: 441
                width: 135
                y: 477
                title: "Save changes"
                primary: true
                enabled: ui.dirty
                onPressed: ui.save()
            }
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: parent.radius
            border.width: 1
            border.color: ui.stroke
        }
    }
}
