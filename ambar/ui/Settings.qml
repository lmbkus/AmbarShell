pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion
import "WidgetCatalog.js" as Catalog

Item {
    id: ui
    readonly property int iconSize: 19
    property var original: ({})
    property var defaults: ({})
    property var draft: original
    property var stats: ({})
    property string timeLabel: "19:47"
    property int section: 0
    property bool arranging: false
    property var metrics: stats
    property var levels: []
    property bool cavaMissing: false
    property date now: new Date()
    readonly property var layout: draft.widgetLayout || ({})
    readonly property int widgetCount: Catalog.entries.filter(item => !!layout[item[0]]).length
    Design { id: design; palette: ui.base; motion: Motion.duration(ui.draft, 210, 180) }
    readonly property var groups: [
        ["Appearance",[0,7,8]],
        ["Notch",[2,1]],
        ["Sidebar",[13]],
        ["Widgets",[9,10,16]],
        ["Animations",[3,11]],
        ["Notifications",[5]],
        ["Media",[14,6]],
        ["Windows",[17,4,12]],
        ["Performance",[15]]
    ]
    readonly property var group: groups.find(g => g[1].includes(section)) || groups[0]
    readonly property int groupIndex: Math.max(0,groups.findIndex(g => g[1].includes(section)))
    readonly property var nav: groups.reduce((a,g) => a.concat(g[1]),[])
    function chooseGroup(index) { section = groups[index][1][0]; }
    function place(key,x,y,size) {
        let next = Object.assign({},layout);
        if (size) next[key] = [x,y,size];
        else delete next[key];
        setOption("widgetLayout",next);
    }
    function arrange(enabled) {
        arranging = enabled;
        forceActiveFocus();
    }
    function toggleWidget(def) {
        if (layout[def[0]]) place(def[0],0,0,0);
        else placeWidget(def);
    }
    property bool saving: false
    property string errorText: ""
    readonly property bool dirty: Object.keys(defaults).some(k => JSON.stringify(draft[k]) !== JSON.stringify(original[k]))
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
    readonly property var pages: ["Style","Bar & clock","Overview","Timing","Style","Notifications","Recording","Palettes","Details","Collection","Style","Transitions","Spacing","Sidebar","Audio","Performance","Weather","Layout"]
    readonly property var choices: [
        [
            ["accent", "Accent color", "Palette or a fixed color", ["auto", "#ffb460", "#ff8e7a", "#f3a5d6", "#baaffe", "#8ac5ff", "#82dbc3"], ["Auto", "Amber", "Coral", "Rose", "Lilac", "Sky", "Mint"]],
            ["shape", "Bar corners", "Shape of the side panels", [18, 10, 4], ["Round", "Soft", "Square"]],
            ["opacity", "Bar opacity", "Background of both panels", [80, 90, 100], ["80%", "90%", "100%"]]
        ],
        [
            ["hour12", "Clock format", "Time inside the notch", [false, true], ["24 h", "12 h"]],
            ["seconds", "Show seconds", "Updates the clock every second"],
            ["username", "Username", "Show your name on wide screens"],
            ["ram", "Memory usage", "Show RAM on wide screens"],
            ["address", "IP address and prefix", "Super + U hides the local address."],
            ["battery", "Battery percentage", "Keep the icon when the number is hidden"]
        ],
        [
            ["first", "Start page", "When opening from the clock or Super + Shift + A", [0, 1, 6], ["Overview", "Player", "Calendar"]],
            ["pageEffect","Tab transition","Switch between notch pages",["glide","rise","zoom","fade","off"],["Glide","Rise","Zoom","Fade","Off"]],
            ["calendarEffect","Calendar","Months and daily notes",["cascade","slide","fade","off","wave"],["Cascade","Slide","Fade","Off","Wave"]],
            ["track", "Track title", "Show the playing track next to the clock"],
            ["feedback", "Volume and brightness", "How long the indicator stays visible", [0, 800, 1350, 2200], ["Off", "Short", "Normal", "Long"]]
        ],
        [
            ["motion", "Shell speed", "Notch, panels, widgets and wallpaper", [0, 220, 360, 520], ["Off", "Quick", "Fluid", "Soft"]],
            ["panelEffect","Panel entrance","Side panels and notifications",["glide","slide","rise","fade"],["Glide","Slide","Rise","Fade"]],
            ["windowSpeed","Window speed","Windows and workspaces",[75,100,135],["Short","Normal","Long"]],
            ["wallMotion", "Wallpaper reveal", "Transition between wallpapers", [0, 400, 780], ["Off", "Fast", "Smooth"]]
        ],
        [
            ["windows", "Window motion", "Opening and closing", ["glide", "spring", "zoom", "off"], ["Glide", "Spring", "Zoom", "Off"]],
            ["spaces", "Workspace motion", "Switching desktops", ["slide", "fade", "vertical", "pan", "off"], ["Slide", "Fade", "Vertical", "Pan", "Off"]],
            ["corners", "Corner radius", "Application windows", [0, 8, 15, 22], ["0 px", "8 px", "15 px", "22 px"]],
            ["border", "Border width", "Around tiled windows", [0, 1, 2, 3], ["Off", "1 px", "2 px", "3 px"]],
            ["blur", "Background blur", "Soften translucent surfaces"]
        ],
        [
            ["drawerSpeed", "Panel motion", "Notification panel speed", [0, 190, 320], ["Off", "Fast", "Smooth"]],
            ["timeout", "Popup duration", "Time on screen", [3000, 5000, 8000], ["3 s", "5 s", "8 s"]],
            ["preview", "Show message body", "Keep titles visible when previews are off"]
        ],
        [
            ["fps", "Frame rate", "Frames per second", [15, 24, 30, 60], ["15", "24", "30", "60"]],
            ["quality", "Video quality", "Higher quality uses more space", [28, 23, 18], ["Small", "Balanced", "High"]],
            ["encoder", "Encoding speed", "Fastest uses the least CPU", ["ultrafast", "superfast", "veryfast"], ["Fastest", "Faster", "Fast"]],
            ["container", "Video format", "Saved in Videos/Recordings", ["mkv", "mp4"], ["MKV", "MP4"]]
        ],
        [], [], [],
        [
            ["widgetOpacity","Tile opacity","Background behind each widget",[0,60,82,96],["0%","60%","82%","96%"]],
            ["widgetStyle","Corners","Shape of the tiles",["soft","round","square"],["Soft","Round","Square"]],
            ["widgetEntry","Entrance","When widgets appear",[0,180,360,600],["Off","Quick","Soft","Slow"]],
            ["widgetScreen","Displays","Where to show the layout",["primary","all"],["Main","All"]],
            ["widgetSnap","Snap to grid","Align widgets while dragging"]
        ],
        [
            ["notchEffect","Notch","From the top edge",["drop","expand","float","fold","spring","bloom"],["Drop","Expand","Float","Fold","Spring","Bloom"]],
            ["wallGallery","Gallery","Super + Shift + P",["dock","carousel","grid"],["Bottom","Compact","Grid"]],
            ["wallEffect","Wallpaper","Speed in Timing",["dissolve","slide","split","zoom"],["Fade","Slide","Split","Zoom"]],
            ["launcherMotion","Launcher","Applications menu",["rise","fade","off"],["Rise","Fade","Off"]]
        ],
        [
            ["gapInner","Inner gap","Between tiled windows",[0,3,5,8],["Off","3 px","5 px","8 px"]],
            ["gapOuter","Outer gap","Distance from edges",[0,6,11,18],["Off","6 px","11 px","18 px"]],
            ["shadow","Window shadows","Add depth around windows"]
        ],
        [
            ["edgeStyle","Edge handles","Notepad / Paint · Activity",["subtle","hover","keys"],["Subtle","Hover","Keys only"]],
            ["edgeWidth","Panel width","Both edges",[35,41,50],["Slim","Medium","Wide"]],
            ["edgeSpeed","Slide duration","Opening and closing",[0,175,280],["Off","Quick","Smooth"]]
        ],
        [
            ["pulse","Notch CAVA","Only while playing"],
            ["volumeStep","Volume step","Audio keys",[2,5,10],["2%","5%","10%"]],
            ["voiceFormat","Voice notes","Music/Voice Notes",["flac","opus"],["FLAC","Opus"]]
        ],
        [
            ["poll","Status refresh","When the notch is closed",[8,15,30],["8 s","15 s","30 s"]],
            ["economy","Power saver","Reduce motion in panels and widgets"]
        ],
        [], []
    ]
    property bool finding: false
    property var locations: []
    property string locationHint: ""
    readonly property string homeCity: (draft.weatherCity || "Off").split("|")[0]
    signal lookup(string mode, string query)
    function searchCity(detect) {
        if (finding || saving || (!detect && cityInput.text.trim().length < 2)) return;
        locations = [];
        locationHint = "";
        lookup(detect ? "detect" : "search",detect ? "" : cityInput.text.trim());
    }
    function locationResults(result) {
        locations = result.rows || [];
        locationHint = result.error ? "Search unavailable" : locations.length ? "" : "No results";
    }
    function selectCity(value) {
        if (saving) return;
        locationHint = "";
        setOption("weatherCity",value);
        if (value === "Off" && layout.weather) place("weather",0,0,0);
        if (value !== "Off" && !layout.weather) {
            const def = Catalog.entries.find(row => row[0] === "weather");
            placeWidget(def);
        }
    }
    function placeWidget(def) { place(def[0],def[3],def[4],100); }
    signal commit(var values)
    signal cancel
    function setOption(key, value) {
        if (saving)
            return;
        let next = Object.assign({}, draft);
        next[key] = value;
        draft = next;
        if (key === "windows" || key === "spaces") {
            if (key === "windows") windows.replay();
            else { spaceDemo.stop(); if (value !== "off" && design.quick) spaceDemo.restart(); else stage.phase = 1; }
        }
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
        if (arranging && (e.key === Qt.Key_Return || e.key === Qt.Key_Escape))
            arrange(false);
        else if (e.key === Qt.Key_Escape && !saving)
            ui.cancel();
        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_S)
            save();
        else if (arranging) return;
        else if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) {
            const ordered = nav;
            section = ordered[(ordered.indexOf(section)+(e.key===Qt.Key_PageDown ? 1 : -1)+ordered.length)%ordered.length];
        } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9)
            chooseGroup(e.key - Qt.Key_1);
        else
            return;
        e.accepted = true;
    }
    component Label: Text {
        color: ui.base.fg
        font.family: design.font
        font.pixelSize: 14
        font.weight: Font.DemiBold
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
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
            color: tap.pressed ? Qt.alpha(ui.base.fg,0.12) : "transparent"
            border.width: tap.activeFocus ? 2 : 0
            border.color: ui.base.fg
        }
    }
    component Action: Rectangle {
        id: btn
        Behavior on color { ColorAnimation { duration: design.quick } }
        Behavior on opacity { NumberAnimation { duration: design.quick } }
        scale: !design.quick ? 1 : hit.pressed ? 0.956 : hit.containsMouse ? 1.015 : 1
        Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        property string title
        property int labelSize: 13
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
            font.pixelSize: btn.labelSize
        }
        Click {
            id: hit
            onClicked: btn.pressed()
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: !ui.arranging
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
        visible: !ui.arranging
        anchors.centerIn: parent
        opacity: ui.ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.duration(ui.draft, 170, 155)
            }
        }
        anchors.verticalCenterOffset: ui.ready ? 14 : 27
        Behavior on anchors.verticalCenterOffset {
            NumberAnimation {
                duration: Motion.duration(ui.draft, 210, 155)
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
            }
        }
        width: 840
        height: 642
        scale: Math.min(1, (ui.width - 24) / width, (ui.height - 84) / height) * (0.975 + opacity*0.025)
        color: ui.base.bg
        radius: 25
        enabled: !ui.saving
        MouseArea {
            anchors.fill: parent
        }
        Rectangle {
            id: navigation
            x: 1; y: 1; width: 206; height: card.height-2
            topLeftRadius: 24; bottomLeftRadius: 24
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint(ui.base.bg,Qt.alpha(ui.accent,0.088)) }
                GradientStop { position: 0.57; color: Qt.tint(ui.base.bg,Qt.alpha(ui.base.fg,0.032)) }
                GradientStop { position: 1; color: Qt.tint(ui.base.bg,Qt.alpha(ui.accent,0.045)) }
            }
            SettingsIcon {
                kind: 10; x: 32; y: 38; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.accent
                baseColor: ui.base.bg
                rotation: ui.groupIndex*40
                Behavior on rotation { NumberAnimation { duration: design.quick*1.8; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
            }
            Label {
                x: 72; y: 22; height: 30
                text: "Ambar"; font.pixelSize: 22; font.letterSpacing: -0.75; font.bold: true
            }
            Label {
                x: 73; y: 52; height: 15
                text: "SETTINGS"; font.pixelSize: 10; font.letterSpacing: 1.8; color: ui.muted
            }
            Rectangle {
                x: 13; y: 94 + ui.groupIndex*49
                width: 181; height: 43; radius: 13
                color: Qt.alpha(ui.accent,0.135)
                Behavior on y {
                    enabled: ui.ready
                    NumberAnimation { duration: Motion.duration(ui.draft,320,230); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
                }
                Rectangle {
                    width: 4; height: 17; x: 170; y: 13; radius: 2; color: ui.accent
                }
            }
            Column {
                x: 13; y: 94; spacing: 6
                Repeater {
                    model: ui.groups
                    Rectangle {
                        id: tab
                        required property var modelData
                        required property int index
                        readonly property bool current: ui.groupIndex === index
                        objectName: "group" + index
                        width: 181; height: 43; radius: 13
                        color: !current && navHit.containsMouse ? Qt.alpha(ui.base.fg,0.06) : "transparent"
                        Behavior on color { ColorAnimation { duration: design.quick } }
                        SettingsIcon {
                            x: 14; y: 12; width: ui.iconSize; height: ui.iconSize; kind: tab.index
                            strokeColor: tab.current ? ui.accent : ui.muted
                        }
                        Label {
                            x: navHit.containsMouse && !tab.current && design.quick ? 49 : 46
                            height: parent.height; text: tab.modelData[0]
                            font.weight: tab.current ? Font.DemiBold : Font.Medium
                            color: tab.current ? ui.accent : ui.base.fg
                            Behavior on x { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                            Behavior on color { ColorAnimation { duration: design.quick } }
                        }
                        Click { id: navHit; onClicked: ui.chooseGroup(tab.index) }
                    }
                }
            }
            Rectangle { x: 22; y: 576; width: 162; height: 1; color: ui.stroke }
            Rectangle {
                x: 13; y: 587; width: 181; height: 41; radius: 12
                color: resetMouse.containsMouse ? ui.stroke : "transparent"
                SettingsIcon { kind: 9; x: 14; y: 11; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.muted }
                Label { x: 46; height: 41; text: "Reset defaults"; font.pixelSize: 13; color: ui.muted }
                Click {
                    id: resetMouse
                    objectName: "resetSettings"
                    onClicked: {
                        const next = Object.assign({}, ui.defaults);
                        for (const key of Object.keys(ui.original)) {
                            if (key.startsWith("lock")) next[key] = ui.original[key];
                        }
                        ui.draft = next;
                    }
                }
            }
        }
        Item {
            x: 236
            y: 15
            width: 576
            height: 538
            Label {
                y: 9; height: 38
                text: ui.group[0]; font.pixelSize: 27; font.letterSpacing: -0.8; font.bold: true
            }
            Row {
                y: 59; spacing: 25
                visible: ui.group[1].length > 1
                Repeater {
                    model: ui.group[1]
                    Item {
                        id: chip
                        required property int modelData
                        readonly property bool current: modelData === ui.section
                        objectName: "nav" + modelData
                        width: subtitle.implicitWidth + 6; height: 35
                        Label {
                            id: subtitle; anchors.horizontalCenter: parent.horizontalCenter; height: 24; font.pixelSize: 13
                            color: chip.current ? ui.accent : selectTab.containsMouse ? ui.base.fg : ui.muted
                            text: ui.pages[chip.modelData]
                            Behavior on color { ColorAnimation { duration: design.quick } }
                        }
                        Rectangle {
                            y: 32; height: 3; radius: 2; anchors.horizontalCenter: parent.horizontalCenter
                            width: chip.current ? chip.width : 0; color: ui.accent
                            Behavior on width { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                        }
                        Click { id: selectTab; onClicked: ui.section = chip.modelData }
                    }
                }
            }
            Label {
                visible: ui.group[1].length === 1
                x: 1; y: 55; color: ui.muted; font.weight: Font.Normal; font.pixelSize: 13
                text: ui.section === 13 ? "Notepad, Paint and Activity" : ui.section === 5 ? "Notification center" : "Background activity"
            }
            Rectangle { y: 93; width: parent.width; height: 1; color: ui.stroke; z: -1 }
            Rectangle {
                x: 542; y: 12; width: 34; height: 34; radius: 17
                color: closeMouse.containsMouse ? ui.base.line : Qt.alpha(ui.base.fg,0.055)
                SettingsIcon { anchors.centerIn: parent; kind: 11; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.base.fg }
                Click { id: closeMouse; enabled: !ui.saving; onClicked: ui.cancel() }
            }
            Item {
                id: body
                width: 576; y: 0; height: 555
                property real entrance: 1
                transform: Translate { y: (1-body.entrance)*9 }
                opacity: 0.55+entrance*0.45
                Connections {
                    target: ui
                    function onSectionChanged() {
                        if (ui.ready && design.quick) rowTransition.restart();
                    }
                }
                NumberAnimation {
                    id: rowTransition; target: body; property: "entrance"
                    from: 0; to: 1; duration: Motion.duration(ui.draft,280,205); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
                }
            Item {
                id: hero
                x: 0
                y: 112
                width: 576
                height: 180
                visible: ui.section === 0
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
                    Behavior on radius { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    Behavior on color { ColorAnimation { duration: design.quick } }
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
                        Rectangle { width: 7; height: 7; anchors.verticalCenter: parent.verticalCenter; radius: 4; color: ui.accent }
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
                    Behavior on radius { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    Behavior on color { ColorAnimation { duration: design.quick } }
                    color: Qt.alpha(ui.base.bg, (ui.draft.opacity ?? 100) / 100)
                    Row {
                        anchors.centerIn: parent
                        spacing: 12
                        SettingsIcon { kind: 6; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.accent }
                        SettingsIcon { kind: 5; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.accent }
                        SettingsIcon { kind: 1; width: ui.iconSize; height: ui.iconSize; strokeColor: ui.accent }
                    }
                }
                Label {
                    x: 17
                    y: 135
                    width: 398
                    text: ui.selected === "auto" ? (ui.stats.name || "Wallpaper") : ui.selected
                    font.pixelSize: 19
                    color: "#fff8eb"
                }
                Row {
                    x: 461
                    y: 142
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
                y: 127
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
                y: 127
                sourceComponent: Item {
                    id: library
                    readonly property var names: Object.keys(ui.catalog)
                    readonly property var groups: ["Warm", "Coral", "Rose", "Violet", "Blue", "Aqua", "Leaf", "Stone", "Velvet", "Coast", "Neon", "Dusk", "Classics"]
                    property string family: ui.catalog[ui.selected]?.group || "Warm"

                    Grid {
                        id: familyGrid
                        columns: 7
                        spacing: 4
                        Repeater {
                            model: library.groups
                            Rectangle {
                                id: groupTab
                                required property string modelData
                                objectName: "family-" + modelData
                                readonly property bool current: modelData === library.family
                                width: (library.width - (familyGrid.columns - 1) * familyGrid.spacing) / familyGrid.columns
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
                        y: 82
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
                                    x: 106
                                    y: 74
                                    width: 23
                                    height: 23
                                    radius: 12
                                    color: sample.chosen ? sample.ink.amber : "transparent"
                                    border.width: 1
                                    border.color: sample.chosen ? sample.ink.amber : sample.ink.muted
                                    SettingsIcon {
                                        visible: sample.chosen; anchors.centerIn: parent
                                        width: ui.iconSize; height: ui.iconSize; kind: 13; strokeColor: sample.ink.bg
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
                        y: 317
                        width: 576
                        height: 64
                        radius: 14
                        color: wallpaperHit.containsMouse ? ui.base.line : ui.base.panel
                        border.color: ui.selected === "auto" ? ui.accent : "transparent"
                        SettingsIcon {
                            x: 15; anchors.verticalCenter: parent.verticalCenter
                            width: ui.iconSize; height: ui.iconSize; kind: 33; strokeColor: ui.accent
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
            Item {
                visible: ui.section === 9
                y: 113; width: 576; height: 426
                Grid {
                    columns: 4
                    spacing: 8
                    Repeater {
                        model: Catalog.entries
                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property bool onDesk: !!ui.layout[modelData[0]]
                            objectName: "widget-" + modelData[0]
                            width: 138; height: 64; radius: 13
                            color: onDesk ? Qt.alpha(ui.accent,0.12) : choose.containsMouse ? ui.stroke : ui.base.panel
                            border.width: onDesk ? 1 : 0
                            border.color: Qt.alpha(ui.accent,0.5)
                            Emblem {
                                x: 13; y: 10; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                symbol: tile.modelData[2]
                                color: tile.onDesk ? ui.accent : ui.muted
                            }
                            Emblem {
                                anchors.right: parent.right; anchors.rightMargin: 12; y: 11
                                width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                symbol: tile.onDesk ? "check" : "plus"
                                color: tile.onDesk ? ui.accent : ui.muted
                            }
                            Label {
                                x: 13; y: 34; width: parent.width-22; height: 22
                                text: tile.modelData[1]
                                font.pixelSize: 13
                            }
                            Click {
                                id: choose
                                Accessible.role: Accessible.CheckBox
                                Accessible.name: tile.modelData[1]
                                Accessible.checked: tile.onDesk
                                Accessible.onPressAction: ui.toggleWidget(tile.modelData)
                                onClicked: ui.toggleWidget(tile.modelData)
                            }
                        }
                    }
                }
                Label {
                    y: 375; height: 37; color: ui.muted; font.pixelSize: 13
                    text: ui.widgetCount + " of " + Catalog.entries.length + " on your desktop"
                }
                Action {
                    objectName: "arrange"
                    x: 380; y: 375; width: 196; primary: true
                    enabled: ui.widgetCount > 0
                    title: "Arrange widgets"
                    onPressed: ui.arrange(true)
                }
            }
            Item {
                id: weatherBox
                visible: ui.section === 16
                enabled: visible && !ui.saving
                y: 113; width: 576; height: 425
                Rectangle {
                    width: parent.width; height: 58; radius: 14
                    color: Qt.alpha(ui.accent, 0.09)
                    Emblem {
                        x: 15; anchors.verticalCenter: parent.verticalCenter
                        symbol: "cloud-sun"; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: ui.accent
                    }
                    Label {
                        objectName: "currentCity"
                        x: 48; width: 426; height: parent.height
                        font.pixelSize: 13
                        text: ui.homeCity === "Off" ? "No location" : ui.homeCity
                    }
                    Action {
                        objectName: "weatherOff"
                        anchors.right: parent.right; anchors.rightMargin: 11
                        anchors.verticalCenter: parent.verticalCenter
                        width: 76; height: 34; labelSize: 12
                        title: "Off"; enabled: ui.homeCity !== "Off"
                        onPressed: ui.selectCity("Off")
                    }
                }
                Rectangle {
                    y: 70; width: 370; height: 38; radius: 12
                    color: ui.base.panel
                    border.color: cityInput.activeFocus ? ui.accent : ui.stroke
                    Emblem {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        symbol: "search"; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: ui.muted
                    }
                    Label {
                        x: 37; height: parent.height; text: "City or postal code"
                        visible: !cityInput.text; color: ui.muted; font.pixelSize: 12
                    }
                    TextInput {
                        id: cityInput
                        objectName: "cityQuery"
                        x: 37; width: parent.width-50; height: parent.height
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: design.font; font.pixelSize: 13
                        clip: true; selectByMouse: true; maximumLength: 110
                        color: ui.base.fg; selectionColor: ui.accent; selectedTextColor: ui.base.bg
                        onAccepted: ui.searchCity(false)
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) {
                                ui.save(); e.accepted = true;
                            }
                        }
                    }
                }
                Action {
                    objectName: "citySearch"; x: 378; y: 70; width: 94; height: 38
                    title: "Search"; primary: true; labelSize: 12
                    enabled: !ui.finding && cityInput.text.trim().length >= 2
                    onPressed: ui.searchCity(false)
                }
                Action {
                    objectName: "cityDetect"; x: 480; y: 70; width: 96; height: 38
                    title: "Detect"; labelSize: 12; enabled: !ui.finding
                    Accessible.name: "Detect by IP"
                    onPressed: ui.searchCity(true)
                }
                ListView {
                    id: placeList
                    objectName: "placeList"
                    y: 122; width: parent.width; height: parent.height-y
                    clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
                    model: ui.locations
                    delegate: Rectangle {
                        id: location
                        required property var modelData
                        required property int index
                        readonly property bool selected: ui.draft.weatherCity === modelData.value
                        objectName: "place"+index
                        width: placeList.width; height: 45; radius: 12
                        color: selected ? Qt.alpha(ui.accent,0.14) : here.containsMouse ? ui.base.line : ui.base.panel
                        Label {
                            x: 14; width: 218; height: parent.height
                            font.pixelSize: 13
                            text: location.modelData.name
                        }
                        Label {
                            x: 242; width: parent.width-292; height: parent.height
                            font.pixelSize: 12; font.weight: Font.Medium
                            text: location.modelData.area || ""
                            color: ui.muted
                        }
                        Emblem {
                            anchors.right: parent.right; anchors.rightMargin: 15
                            anchors.verticalCenter: parent.verticalCenter
                            width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: location.selected ? ui.accent : ui.muted
                            symbol: location.selected ? "check" : "chevron-right"
                        }
                        Click { id: here; onClicked: ui.selectCity(location.modelData.value) }
                    }
                }
                Label {
                    y: placeList.y; height: 36; width: parent.width
                    visible: !ui.locations.length && !!text
                    font.pixelSize: 12; color: ui.muted
                    horizontalAlignment: Text.AlignHCenter
                    text: ui.finding ? "Searching…" : ui.locationHint
                }
            }
            Item {
                id: stage
                property real phase: 1
                NumberAnimation {
                    id: spaceDemo; target: stage; property: "phase"; from: 0; to: 1
                    duration: windows.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
                }
                objectName: "layoutPreview"
                visible: [17,4,12].includes(ui.section)
                y: 112; width: 576
                height: ui.section === 17 ? 258 : ui.section === 12 ? 184 : 128
                clip: true
                Rectangle { anchors.fill: parent; radius: 15; color: ui.base.panel }
                Image {
                    anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                    source: stage.visible ? (ui.stats.wall || "") : ""; sourceSize.width: 648; asynchronous: true
                }
                Rectangle { anchors.fill: parent; color: "#27000000" }
                TileMap {
                    id: windows
                    transform: Translate {
                        x: (1-stage.phase)*(ui.draft.spaces==="pan" ? stage.width : ui.draft.spaces==="slide" ? 80 : 0)
                        y: ui.draft.spaces==="vertical" ? 44*(1-stage.phase) : 0
                    }
                    opacity: ui.draft.spaces === "pan" ? 1 : stage.phase
                    objectName: "windowModel"
                    anchors.fill: parent
                    anchors.margins: 6+(ui.draft.gapOuter ?? 11)
                    Behavior on anchors.margins { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    detailed: stage.visible
                    interactive: true
                    clock: ui.timeLabel
                    layout: ui.draft.tiling || "grid"
                    ink: ui.accent; paper: ui.base.bg; textInk: ui.base.fg
                    edge: ui.draft.focused && ui.draft.focused !== "auto" ? ui.draft.focused : ui.accent
                    inactive: ui.draft.unfocused && ui.draft.unfocused !== "auto" ? ui.draft.unfocused : Qt.alpha(ui.base.fg,0.18)
                    motion: ui.draft.windows || "glide"
                    duration: !stage.visible || !design.quick || motion === "off" ? 0 : Math.min(ui.draft.economy ? 145 : 360,Math.round(235*(ui.draft.windowSpeed ?? 100)/100))
                    gap: (ui.draft.gapInner ?? 5)*2
                    stroke: ui.draft.border ?? 2
                    rounding: (ui.draft.corners ?? 15)*0.75
                    shadows: !!ui.draft.shadow
                    soft: !!ui.draft.blur
                    Behavior on gap { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    Behavior on rounding { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                }
                Rectangle {
                    anchors.centerIn: parent; width: parent.width+32; height: parent.height+32
                    color: "transparent"; radius: 32; border.width: 16; border.color: ui.base.bg
                }
            }
            Item {
                y: 385; width: 576; height: 162
                visible: ui.section === 17
                Label { height: 24; text: "Default layout"; font.pixelSize: 15 }
                Label {
                    height: 24; anchors.right: parent.right
                    text: "Super + Tab   ·   Next layout"; color: ui.muted; font.pixelSize: 12; font.weight: Font.Medium
                }
                Row {
                    y: 34; spacing: 8
                    Repeater {
                        model: ["Grid","Master","Dwindle","Monocle"]
                        Rectangle {
                            id: preset
                            required property string modelData
                            required property int index
                            readonly property bool chosen: (ui.draft.tiling || "grid") === modelData.toLowerCase()
                            objectName: "tiling"+index
                            width: 138; height: 106; radius: 16
                            color: chosen ? Qt.alpha(ui.accent,0.115) : Qt.alpha(ui.base.fg,selectMode.containsMouse ? 0.09 : 0.046)
                            border.width: 1
                            border.color: chosen ? Qt.alpha(ui.accent,0.8) : ui.stroke
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            TileMap {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 22
                                width: 54; height: 35; gap: 3; rounding: 3
                                ink: preset.chosen ? ui.accent : ui.base.soft
                                layout: preset.modelData.toLowerCase()
                                scale: !design.quick ? 1 : selectMode.pressed ? 0.93 : selectMode.containsMouse ? 1.1 : 1
                                Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 70
                                text: preset.modelData; font.pixelSize: 13
                                color: preset.chosen ? ui.accent : ui.base.fg
                            }
                            SettingsIcon {
                                kind: 13; x: 111; y: 9; width: ui.iconSize; height: ui.iconSize
                                visible: preset.chosen; strokeColor: ui.accent
                            }
                            Click {
                                id: selectMode
                                onClicked: {
                                    if (preset.chosen) windows.replay();
                                    else ui.setOption("tiling",preset.modelData.toLowerCase());
                                }
                            }
                        }
                    }
                }
            }
            Rectangle {
                id: sideDemo
                objectName: "sideDemo"
                visible: ui.section === 13
                y: 112; width: 576; height: 158; radius: 16; clip: true
                color: Qt.alpha(ui.base.fg,0.042)
                readonly property int duration: Motion.duration(ui.draft,ui.draft.edgeSpeed ?? 280,280)
                Repeater {
                    model: 2
                    Rectangle {
                        id: demoPane
                        required property int index
                        readonly property bool onLeft: index === 0
                        readonly property color accent: Motion.edgeColor(onLeft,ui.base,ui.accent)
                        objectName: onLeft ? "leftPreview" : "rightPreview"
                        y: 14; height: parent.height-28
                        topLeftRadius: onLeft ? 0 : 12
                        bottomLeftRadius: topLeftRadius
                        topRightRadius: onLeft ? 12 : 0
                        bottomRightRadius: topRightRadius
                        width: 128 + 2.5*(ui.draft.edgeWidth ?? 41)
                        x: onLeft ? 0 : parent.width-width
                        color: Motion.edgeBackground(onLeft,ui.base,accent)
                        Behavior on width {
                            NumberAnimation { duration: sideDemo.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
                        }
                        Column {
                            anchors.centerIn: parent; spacing: 9
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: demoPane.onLeft ? "Notepad / Paint" : "Activity"
                                color: demoPane.accent; font.pixelSize: 15
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: demoPane.onLeft ? "Super + Alt + ←" : "Super + Alt + →"
                                color: ui.muted; font.pixelSize: 12
                            }
                        }
                        Rectangle {
                            x: demoPane.onLeft ? 0 : parent.width-width
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4; height: 42; radius: 2
                            visible: ui.draft.edgeStyle !== "keys"
                            opacity: ui.draft.edgeStyle === "hover" ? 0.25 : 0.85
                            color: demoPane.accent
                        }
                    }
                }
            }
            Column {
                id: rows
                width: 576
                y: sideDemo.visible ? 284 : hero.visible ? 308 : stage.visible ? stage.y+stage.height+12 : 112
                Repeater {
                    model: ui.choices[ui.section]
                    Item {
                        id: field
                        opacity: enabled ? 1 : 0.4
                        required property var modelData
                        required property int index
                        readonly property string keyName: modelData[0]
                        readonly property bool swatch: keyName === "accent"
                        readonly property bool wide: keyName === "first"
                        readonly property var values: modelData[3] || []
                        readonly property var labels: modelData[4] || []
                        readonly property var value: wide && !values.includes(ui.draft[keyName]) ? 0 : ui.draft[keyName]
                        height: ui.section === 4 ? 59 : ui.section === 0 ? 76 : ui.choices[ui.section].length === 6 ? 71 : ui.choices[ui.section].length === 4 ? 97 : wide ? 98 : ui.section === 2 ? 74 : 83
                        width: 576
                        Rectangle {
                            anchors.fill: parent; anchors.bottomMargin: 5
                            radius: 14; color: Qt.alpha(ui.base.fg,fieldHover.hovered ? 0.065 : 0.035)
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            HoverHandler { id: fieldHover }
                        }
                        Label {
                            x: 12
                            y: field.wide ? 0 : (parent.height - 39) / 2
                            text: field.modelData[1]
                            font.pixelSize: 14
                        }
                        Label {
                            x: 12
                            y: field.wide ? 20 : (parent.height - 39) / 2 + 22
                            text: field.swatch ? (field.value === "auto" ? (ui.selected === "auto" ? "Follow the wallpaper" : "From " + ui.selected) : field.labels[field.values.indexOf(field.value)] + "  ·  Fixed shell accent") : field.modelData[2]
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: ui.muted
                        }
                        readonly property bool slider: ["edgeWidth","volumeStep"].includes(keyName)
                        Item {
                            visible: field.slider
                            anchors.right: parent.right; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 280; height: 40
                            Rectangle {
                                id: trackBar
                                width: 196; height: 7; radius: 4; color: ui.base.line
                                anchors.verticalCenter: parent.verticalCenter
                                readonly property int pos: Math.max(0,field.values.indexOf(field.value))
                                Rectangle { width: handle.x+10; height: 7; radius: 4; color: ui.accent }
                                Rectangle {
                                    id: handle; y: -7; width: 21; height: width; radius: 11
                                    x: trackBar.pos/Math.max(1,field.values.length-1)*(trackBar.width-width)
                                    color: ui.accent; border.color: ui.base.fg; border.width: slideHit.activeFocus || slideHit.containsMouse ? 2 : 0
                                    Behavior on x { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                                }
                            }
                            Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: field.labels[trackBar.pos] || "" }
                            MouseArea {
                                id: slideHit; objectName: field.keyName+"Slider"; width: 196; height: 40; hoverEnabled: true; activeFocusOnTab: true
                                function set(i) { ui.setOption(field.keyName,field.values[Math.max(0,Math.min(field.values.length-1,i))]); }
                                function moveTo(px) { set(Math.round((px-10)/(width-20)*(field.values.length-1))); }
                                onPressed: m => { forceActiveFocus(); moveTo(m.x); }
                                onPositionChanged: m => { if (pressed) moveTo(m.x); }
                                Keys.onLeftPressed: set(trackBar.pos-1)
                                Keys.onRightPressed: set(trackBar.pos+1)
                            }
                        }
                        Row {
                            visible: !field.slider
                            anchors.right: parent.right; anchors.rightMargin: 10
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
                                    width: field.wide ? 112 : field.values.length === 6 ? 55 : field.values.length === 5 ? 59 : field.swatch ? (index === 0 ? 70 : 34) : field.values.length === 4 ? 73 : 83
                                    height: 34
                                    radius: field.swatch ? 17 : 10
                                    scale: choiceHit.pressed && design.quick ? 0.94 : 1
                                    Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                                    Behavior on color { ColorAnimation { duration: design.quick } }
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
                                        SettingsIcon {
                                            visible: option.chosen && option.index !== 0; anchors.centerIn: parent
                                            width: ui.iconSize; height: ui.iconSize; kind: 13; strokeColor: ui.base.bg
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
                            anchors.rightMargin: 12
                            objectName: "switch_" + field.keyName
                            visible: !field.values.length
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 44
                            height: 25
                            radius: 13
                            color: field.value ? ui.accent : ui.base.line
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            Rectangle {
                                width: 19
                                height: 19
                                radius: 10
                                y: 3
                                x: field.value ? 22 : 3
                                color: field.value ? ui.base.bg : ui.base.fg
                                Behavior on x {
                                    NumberAnimation {
                                        duration: Motion.duration(ui.draft, 150, 155)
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
            }
            Rectangle {
                y: 556
                width: 576
                height: 1
                color: ui.stroke
            }
            SettingsIcon {
                kind: ui.dirty ? 1 : 13; width: ui.iconSize; height: ui.iconSize; x: 1; y: 583
                strokeColor: ui.dirty ? ui.accent : ui.muted
            }
            Label {
                x: 26
                y: 574
                height: 37
                width: 289
                text: ui.errorText || (ui.saving ? "Saving…" : ui.dirty ? "Unsaved changes" : "All changes saved")
                color: ui.errorText || ui.dirty ? ui.accent : ui.muted
                font.pixelSize: 12
            }
            Action {
                x: 331
                y: 574
                title: ui.dirty ? "Cancel" : "Close"
                enabled: !ui.saving
                onPressed: ui.cancel()
            }
            Action {
                objectName: "applyButton"
                x: 441
                width: 135
                y: 574
                title: ui.saving ? "Saving…" : "Save changes"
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
    Loader {
        active: ui.arranging
        anchors.fill: parent
        sourceComponent: Item {
            MouseArea { anchors.fill: parent }
            DesktopWidgets {
                id: editBoard
                anchors.fill: parent
                preferences: ui.draft
                colors: Object.assign({},ui.base,{amber:ui.accent})
                metrics: ui.metrics
                levels: ui.levels
                cavaMissing: ui.cavaMissing
                now: ui.now
                editing: true
                onPlaced: (name,xPos,yPos,size) => ui.place(name,xPos,yPos,size)
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                width: Math.min(parent.width-12,575)
                height: 49
                color: ui.base.bg
                radius: 18
                Label { x: 17; anchors.verticalCenter: parent.verticalCenter; width: parent.width-145; text: "Drag to move   ·   Scroll to resize" + (ui.layout[editBoard.selected] ? "    "+ui.layout[editBoard.selected][2]+"%" : ""); font.pixelSize: 13 }
                Action { anchors.right: parent.right; anchors.rightMargin: 7; y: 6; title: "Done"; objectName: "done"; primary: true; onPressed: ui.arrange(false) }
            }
        }
    }
}
