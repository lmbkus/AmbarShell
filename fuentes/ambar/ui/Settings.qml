pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion
import "AmbarInk.js" as Ink
import "WidgetCatalog.js" as Catalog

Item {
    id: ui
    readonly property int iconSize: 19
    property var original: ({})
    property var defaults: ({})
    property var draft: original
    property var stats: ({})
    property var appIcons: name => ""
    property string timeLabel: "19:47"
    property int section: 0
    property bool arranging: false
    property var metrics: stats
    property var levels: []
    property bool cavaMissing: false
    property date now: new Date()
    readonly property var layout: draft.widgetLayout || ({})
    readonly property var widgetStyles: draft.widgetStyles || ({})
    property int styleWidgetIndex: 0
    readonly property string styleWidget: Catalog.entries[styleWidgetIndex][0]
    readonly property var activeWidgetStyle: widgetStyles[styleWidget] || ({})
    readonly property bool bareClock: styleWidget === "digital" && !activeWidgetStyle.surface
    readonly property int inheritedTileOpacity: bareClock ? 0 : (draft.widgetOpacity ?? 82)
    readonly property int widgetCount: Catalog.entries.filter(item => !!layout[item[0]]).length
    Design { id: design; palette: ui.base; motion: Motion.duration(ui.draft, 210, 180) }
    signal wallpaperRequested()
    readonly property var groups: [
        ["Wallpaper & style", [0,7,8], "image", "Palettes, colors and bar style"],
        ["Notch", [2,20,1], "panel-top", "Workspaces, status and clock"],
        ["Sidebar", [13], "panel-left", "Notepad, Paint and Activity"],
        ["Widgets", [9,10,18,19,16], "layout-dashboard", "Widgets, colors and effects"],
        ["Animations", [3,11], "orbit", "Timing and transitions"],
        ["Notifications", [5], "bell", "Popups and message previews"],
        ["Media", [6,14], "audio-lines", "Volume and screen recording"],
        ["Windows", [17,4,12], "layers-3", "Tiling, borders and spacing"],
        ["Performance", [15], "gauge", "Refresh rate and power saving"]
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
    function setWidgetStyle(field, value) {
        let next = Object.assign({}, widgetStyles);
        let style = field ? Object.assign({}, activeWidgetStyle) : {};
        if (field) {
            if (value === undefined) delete style[field];
            else style[field] = value;
        }
        if (Object.keys(style).length) next[styleWidget] = style;
        else delete next[styleWidget];
        setOption("widgetStyles", next);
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
    readonly property var base: Ink.palette(stats.theme, selected === "auto" ? stats.wallColors : catalog[selected]?.colors)
    readonly property color accent: !draft.accent || draft.accent === "auto" ? base.amber : draft.accent
    readonly property var surface: Ink.material(base, draft)
    readonly property color highlight: surface.amber
    readonly property color muted: surface.dim
    readonly property color stroke: Qt.alpha(surface.fg, 0.09)
    readonly property var pages: ["Style","Bar & clock","Overview","Timing","Style","Notifications","Recording","Palettes","Details","Collection","Style","Transitions","Spacing","Sidebar","Audio","Performance","Weather","Layout","Per widget","Effects","Workspaces"]
    readonly property var choices: [
        [
            ["gtkMode","GTK 4","Color scheme for compatible apps",["system","light","dark","palette"],["Default","Light","Dark","Ambar"]],
            ["accent", "Accent color", "Palette or a fixed color", ["auto", "#ffb460", "#ff8e7a", "#f3a5d6", "#baaffe", "#8ac5ff", "#82dbc3"], ["Auto", "Amber", "Coral", "Rose", "Lilac", "Sky", "Mint"]],
            ["shape", "Bar corners", "Shape of both top bars", [18, 10, 4], ["Round", "Soft", "Square"]],
            ["opacity", "Bar opacity", "Background of both top bars", [80, 90, 100], ["80%", "90%", "100%"]]
        ],
        [
            ["hour12", "Clock format", "Bar, lock screen and desktop clocks", [false, true], ["24 h", "12 h"]],
            ["seconds", "Show seconds", "Updates the clock every second"],
            ["address", "Local IP", "Show in network tooltip unless privacy mode is on"],
            ["ram", "Memory usage", "Show RAM on wide screens"],
            ["battery", "Battery percentage", "Keep the icon when the number is hidden"]
        ],
        [
            ["username", "User and host", "Show the user and host in the compact notch"],
            ["track", "Now playing", "Show the current song in the compact notch"],
            ["pulse", "Smooth CAVA", "Soften changes in the five audio bars on the notch"],
            ["calendarEffect","Calendar","Months and daily notes",["cascade","slide","fade","off","wave"],["Cascade","Slide","Fade","Off","Wave"]],
            ["feedback", "Volume and brightness", "How long the indicator stays visible", [0, 800, 1350, 2200], ["Off", "Short", "Normal", "Long"]]
        ],
        [
            ["animations","Animations","Shell, windows and workspaces"],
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
            ["stack", "Visible notifications", "Maximum popups on screen", [1,2,3], ["1","2","3"]],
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
            ["digitalFont","Digital clock","Typeface",["Inter","Clarity City","Bebas Neue"],["Inter","Clarity","Bebas"]],
            ["widgetOpacity","Tile opacity","Background behind each widget",[0,60,82,96],["0%","60%","82%","96%"]],
            ["widgetStyle","Corners","Shape of the tiles",["soft","round","square"],["Soft","Round","Square"]],
            ["widgetEntry","Entrance","When widgets appear",[0,180,360,600],["Off","Quick","Soft","Slow"]],
            ["widgetScreen","Displays","Where to show the layout",["primary","all"],["Main","All"]],
            ["widgetSnap","Snap to grid","Align widgets while dragging"]
        ],
        [
            ["notchEffect","Notch","From the top edge",["drop","expand","float","fold","spring","bloom"],["Drop","Expand","Float","Fold","Spring","Bloom"]],
            ["wallGallery","Gallery","Super + Shift + P",["dock","carousel","grid"],["Bottom","Compact","Grid"]],
            ["wallEffect","Wallpaper","Speed in Timing",["circle","fade","slide","split","zoom"],["Circle","Fade","Slide","Split","Zoom"]],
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
            ["volumeStep","Volume step","Audio keys",[2,5,10],["2%","5%","10%"]]
        ],
        [
            ["poll","Status refresh","When the notch is closed",[8,15,30],["8 s","15 s","30 s"]],
            ["economy","Power saver","Reduce motion in panels and widgets"]
        ],
        [], [], [],
        [
            ["widgetGradient", "Widget gradients", "Tint the top of widgets and blend the digital clock text",
             [0,18,36,55], ["Off","Soft","Medium","Strong"]],
            ["widgetShadow", "Widget shadows", "Adjust the depth of all desktop widgets",
             [0,20,34,50], ["Off","Soft","Medium","Strong"]]
        ],
        [
            ["notchApp", "Focused application", "Show its name beside the workspaces"],
            ["workspaceIcons", "App icons", "Show open applications in workspaces"],
            ["workspaceIndicator", "Active workspace", "Highlight style", ["frame","line","pill","dot"], ["Frame","Line","Pill","Dot"]]
        ]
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
    property real reveal: 1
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
        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_F) {
            search.forceActiveFocus();
            search.selectAll();
        } else if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) {
            const ordered = nav;
            section = ordered[(ordered.indexOf(section)+(e.key===Qt.Key_PageDown ? 1 : -1)+ordered.length)%ordered.length];
        } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9)
            chooseGroup(e.key - Qt.Key_1);
        else
            return;
        e.accepted = true;
    }
    function discard() {
        draft = Qt.binding(() => ui.original);
        arranging = false;
        search.clear();
        locations = [];
        locationHint = "";
    }
    function resetEditable() {
        const next = Object.assign({}, original);
        const custom = ["palette", "widgetLayout", "widgetStyles", "weatherCity", "tiling",
                        "focused", "gradient", "unfocused", "popup", "clockTint", "spaceTint", "launcherTint"];
        for (const rows of choices)
            for (const row of rows) custom.push(row[0]);
        for (const name of custom)
            if (name in defaults) next[name] = defaults[name];
        draft = next;
    }
    readonly property var extraSearch: ({
        8: "focused border inactive border gradient end launcher identity notification title workspace color",
        9: "arrange widgets", 16: "detect location search city", 17: "default layout grid master dwindle monocle",
        18: "stack hours and minutes use horizontal clock tile background accent color font opacity",
        20: "workspace icons show icons iconos escritorios espacio activo indicador aplicaciones focused application nombre"
    })
    function matchingPage(index, query) {
        const [title, sections, , caption] = groups[index];
        if (!query || title.toLowerCase().includes(query)) return sections[0];
        for (const page of sections) {
            if (pages[page].toLowerCase().includes(query)) return page;
            if (extraSearch[page]?.includes(query) && !(page === 8 && "workspace".startsWith(query))) return page;
            if (choices[page].some(row => [row[1], row[2], ...(row[4] || [])].join(" ").toLowerCase().includes(query)))
                return page;
        }
        if (index === 3 && Catalog.entries.some(row => row[1].toLowerCase().includes(query))) return 9;
        return caption.toLowerCase().includes(query) ? sections[0] : -1;
    }
    component Label: Text {
        color: ui.surface.fg
        font.family: design.font
        font.pixelSize: 14
        font.weight: Font.Medium
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component OptionText: Label {
        font.pixelSize: 13
        font.weight: Font.Normal
    }
    component OptionButton: Action {
        labelSize: 12
        labelWeight: Font.Normal
    }
    component WidgetRow: Rectangle {
        id: row
        required property string title
        width: parent.width
        height: 60
        radius: 12
        color: ui.surface.panel
        OptionText {
            x: 14
            height: parent.height
            text: row.title
        }
    }
    component WidgetChoice: AmbarSelect {
        p: ui.surface
        motion: design.quick
        font.family: design.font
    }
    component Click: MouseArea {
        id: tap
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: true
        Keys.onSpacePressed: event => { if (!event.isAutoRepeat) clicked(null); }
        Keys.onReturnPressed: event => { if (!event.isAutoRepeat) clicked(null); }
        Keys.onEnterPressed: event => { if (!event.isAutoRepeat) clicked(null); }
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: tap.pressed ? Qt.alpha(ui.surface.fg,0.12) : "transparent"
            border.width: tap.activeFocus ? 2 : 0
            border.color: ui.surface.focus
        }
    }
    component Action: Rectangle {
        id: btn
        Behavior on color { ColorAnimation { duration: design.quick } }
        scale: !design.quick ? 1 : hit.pressed ? 0.956 : hit.containsMouse ? 1.015 : 1
        Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        property string title
        property int labelSize: 13
        property int labelWeight: Font.Medium
        property bool primary: false
        signal pressed
        width: 100
        height: 37
        radius: 12
        border.width: primary ? 0 : 1
        border.color: hit.activeFocus ? ui.surface.focus : enabled ? ui.surface.line : ui.stroke
        color: !enabled ? Qt.alpha(ui.surface.fg, 0.035)
            : primary ? (hit.containsMouse ? ui.surface.focus : ui.highlight)
            : hit.containsMouse ? ui.surface.hover : ui.surface.control
        Label {
            anchors.centerIn: parent
            text: btn.title
            color: !btn.enabled ? ui.surface.muted : btn.primary
                ? Ink.contrast(btn.color) : ui.surface.fg
            font.pixelSize: btn.labelSize
            font.weight: btn.labelWeight
        }
        Click {
            id: hit
            Accessible.role: Accessible.Button
            Accessible.name: btn.title
            onClicked: btn.pressed()
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: !ui.arranging
        anchors.topMargin: 46
        color: "#42000000"
        opacity: ui.reveal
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
        opacity: ui.reveal
        anchors.verticalCenterOffset: 14
        transform: Translate { y: 12 * (1 - ui.reveal) }
        width: 958
        height: 642
        scale: Math.min(1, (ui.width - 24) / width, (ui.height - 84) / height) * (0.975 + ui.reveal * 0.025)
        color: ui.surface.bg
        radius: 16
        border.width: 1
        border.color: ui.stroke
        enabled: !ui.saving
        MouseArea {
            anchors.fill: parent
        }
        Rectangle {
            id: navigation
            width: 316
            height: parent.height
            color: ui.surface.deep
            topLeftRadius: card.radius
            bottomLeftRadius: card.radius
            readonly property string query: search.text.trim().toLowerCase()
            readonly property var matches: ui.groups.map((group, index) => ui.matchingPage(index, query))

            function selectMatch(section) {
                if (section < 0) return;
                ui.section = section;
                search.clear();
                ui.forceActiveFocus();
            }
            Rectangle {
                id: searchBox
                x: 14; y: 16; width: parent.width - 28; height: 43
                radius: height / 2
                color: ui.surface.control
                border.color: search.activeFocus ? ui.surface.focus : ui.surface.line
                Emblem {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 16; font.pixelSize: 17; color: ui.surface.soft
                    symbol: "search"
                }
                TextInput {
                    id: search
                    objectName: "settingsSearch"
                    x: 44
                    height: parent.height
                    width: parent.width - 82
                    clip: true
                    selectByMouse: true
                    color: ui.surface.fg
                    verticalAlignment: TextInput.AlignVCenter
                    selectionColor: ui.highlight
                    selectedTextColor: ui.surface.ink
                    activeFocusOnTab: true
                    font.family: design.font
                    font.pixelSize: 14
                    Accessible.name: "Search settings"
                    onAccepted: navigation.selectMatch(navigation.matches.find(page => page >= 0) ?? -1)
                    Keys.onEscapePressed: {
                        clear();
                        ui.forceActiveFocus();
                    }
                    Label {
                        anchors.fill: parent
                        visible: !search.text && !search.preeditText
                        text: "Search settings"
                        color: ui.surface.soft
                        font.weight: Font.Normal
                    }
                }
                Item {
                    width: 32; height: 32
                    anchors.right: parent.right; anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !!search.text
                    Emblem { anchors.centerIn: parent; symbol: "x"; color: ui.surface.fg; font.pixelSize: 15 }
                    Click { Accessible.name: "Clear search"; onClicked: { search.clear(); search.forceActiveFocus(); } }
                }
            }
            Column {
                x: 12; y: 73; width: parent.width - 24
                spacing: 2
                Repeater {
                    model: ui.groups
                    Item {
                        id: tab
                        required property var modelData
                        required property int index
                        readonly property int targetPage: navigation.matches[index]
                        readonly property bool current: ui.groupIndex === index
                        readonly property bool searching: navigation.query !== ""
                        readonly property bool first: searching || [0, 4, 7].includes(index)
                        readonly property bool last: searching || [3, 6, ui.groups.length - 1].includes(index)
                        objectName: "group" + index
                        width: parent.width
                        height: 48 + (!searching && first && index ? 7 : 0)
                        visible: targetPage >= 0
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width; height: 48
                            topLeftRadius: tab.first ? 16 : 4
                            topRightRadius: topLeftRadius
                            bottomLeftRadius: tab.last ? 16 : 4
                            bottomRightRadius: bottomLeftRadius
                            color: tab.current ? Qt.tint(ui.surface.panel, Qt.alpha(ui.highlight, 0.16))
                                : navHit.containsMouse ? ui.surface.line : ui.surface.panel
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            Rectangle {
                                width: 31; height: 31; radius: 16
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                color: tab.current ? ui.highlight : Qt.alpha(ui.highlight, 0.16)
                                Emblem {
                                    anchors.centerIn: parent
                                    symbol: tab.modelData[2]
                                    font.pixelSize: 16
                                    color: tab.current ? ui.surface.bg : ui.highlight
                                }
                            }
                            Label {
                                x: 56; y: 5; height: 21
                                text: tab.modelData[0]
                                font.pixelSize: 14
                                font.weight: Font.Medium
                            }
                            Label {
                                x: 56; y: 25; height: 17
                                width: parent.width - x - 16
                                text: tab.searching && tab.targetPage >= 0 && tab.targetPage !== tab.modelData[1][0]
                                    ? ui.pages[tab.targetPage] : tab.modelData[3]
                                font.pixelSize: 12
                                font.weight: Font.Normal
                                color: tab.current ? ui.surface.soft : ui.muted
                            }
                            Click {
                                id: navHit
                                Accessible.role: Accessible.Button
                                Accessible.name: tab.modelData[0]
                                onClicked: navigation.selectMatch(tab.targetPage)
                            }
                        }
                    }
                }
                Label {
                    visible: navigation.matches.every(page => page < 0)
                    width: parent.width; height: 44
                    horizontalAlignment: Text.AlignHCenter
                    text: "No matching settings"
                    color: ui.muted
                }
            }
            Rectangle {
                x: 12; y: 590; width: parent.width - 24; height: 38; radius: 14
                color: resetMouse.containsMouse ? ui.stroke : "transparent"
                Emblem {
                    x: 19; anchors.verticalCenter: parent.verticalCenter
                    symbol: "rotate-ccw"; color: ui.muted; font.pixelSize: 17
                }
                Label { x: 56; height: parent.height; text: "Reset defaults"; font.pixelSize: 13; color: ui.surface.soft }
                Click {
                    id: resetMouse
                    objectName: "resetSettings"
                    Accessible.name: "Reset defaults"
                    onClicked: ui.resetEditable()
                }
            }
        }
        Item {
            x: 349
            y: 15
            width: 576
            height: 538
            Label {
                y: 3; height: 38
                text: ui.group[0]
                objectName: "sectionTitle"
                font.pixelSize: 23
                font.weight: Font.DemiBold
                font.letterSpacing: -0.55
            }
            Row {
                y: 56; spacing: 5
                visible: ui.group[1].length > 1 && ui.section !== 0
                Repeater {
                    model: ui.group[1]
                    Rectangle {
                        id: chip
                        required property int modelData
                        readonly property bool current: modelData === ui.section
                        objectName: "nav" + modelData
                        width: subtitle.implicitWidth + 30
                        height: 35; radius: 18
                        color: current ? Qt.alpha(ui.highlight, 0.22) : selectTab.containsMouse ? ui.surface.panel : "transparent"
                        Label {
                            id: subtitle
                            anchors.centerIn: parent
                            font.pixelSize: 13
                            color: chip.current ? ui.highlight : ui.surface.soft
                            text: ui.pages[chip.modelData]
                        }
                        Click { id: selectTab; Accessible.name: subtitle.text; onClicked: ui.section = chip.modelData }
                    }
                }
            }
            Label {
                visible: ui.group[1].length === 1
                x: 1; y: 53
                color: ui.muted
                font.weight: Font.Normal
                font.pixelSize: 13
                text: ui.group[3]
            }
            Rectangle {
                x: 542; y: 6; width: 34; height: 34; radius: 17
                color: closeMouse.containsMouse ? ui.surface.line : ui.surface.panel
                Emblem { anchors.centerIn: parent; symbol: "x"; font.pixelSize: 17; color: ui.surface.fg }
                Click { id: closeMouse; Accessible.name: "Close settings"; enabled: !ui.saving; onClicked: ui.cancel() }
            }
            Item {
                id: body
                width: 576; y: 0; height: 555
                property real entrance: 1
                transform: Translate { y: (1-body.entrance)*9 }
                opacity: 0.68 + entrance * 0.32
                Connections {
                    target: ui
                    function onSectionChanged() {
                        if (ui.ready && design.quick) rowTransition.restart();
                    }
                }
                NumberAnimation {
                    id: rowTransition; target: body; property: "entrance"
                    from: 0; to: 1; duration: Motion.duration(ui.draft, 265, 195); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide
                }
            Item {
                id: hero
                y: 54
                width: parent.width
                height: 264
                visible: ui.section === 0
                Rectangle {
                    width: 376
                    height: 211
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: 16
                    color: ui.surface.panel
                    clip: true
                    Emblem {
                        anchors.centerIn: parent
                        symbol: "image"; font.pixelSize: 30; color: ui.muted
                    }
                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        source: hero.visible ? (ui.stats.wall || "") : ""
                        sourceSize.width: 752
                        asynchronous: true
                        cache: false
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 32
                        height: parent.height + 32
                        radius: 32
                        border.width: 16
                        border.color: ui.surface.bg
                        color: "transparent"
                    }
                }
                Row {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Repeater {
                        model: [["image", "Wallpapers"], ["palette", "Colors"], ["sliders-horizontal", "Details"]]
                        Rectangle {
                            id: shortcut
                            required property int index
                            required property var modelData
                            objectName: "appearanceShortcut" + index
                            width: contents.width + 38
                            height: 38
                            radius: height / 2
                            color: Qt.alpha(ui.highlight, jump.containsMouse ? 0.32 : 0.21)
                            enabled: index !== 0 || !ui.dirty
                            opacity: enabled ? 1 : 0.55
                            Row {
                                id: contents; spacing: 9
                                anchors.centerIn: parent
                                Emblem {
                                    anchors.verticalCenter: parent.verticalCenter
                                    symbol: shortcut.modelData[0]
                                    color: ui.highlight
                                    font.pixelSize: 16
                                }
                                Label {
                                    text: shortcut.modelData[1]
                                    color: ui.surface.fg
                                    font.pixelSize: 13
                                }
                            }
                            Click {
                                id: jump
                                Accessible.name: shortcut.modelData[1]
                                onClicked: {
                                    if (shortcut.index === 0) ui.wallpaperRequested();
                                    else ui.section = shortcut.index === 1 ? 7 : 8;
                                }
                            }
                        }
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
                        model: [["focused", "Focused border"], ["gradient", "Gradient end"], ["unfocused", "Inactive border"], ["popup", "Notification title"], ["clockTint", "Identity"], ["spaceTint", "Workspace"], ["launcherTint", "Launcher"]]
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
                            OptionText {
                                width: 142
                                height: parent.height
                                font.pixelSize: 12
                                text: detail.modelData[1]
                            }
                            Rectangle {
                                x: 146
                                anchors.verticalCenter: parent.verticalCenter
                                width: 100
                                height: 30
                                radius: 9
                                color: ui.surface.control
                                border.color: hex.activeFocus ? (hex.valid ? ui.surface.focus : ui.surface.coral) : ui.surface.line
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
                                    font.pixelSize: 11
                                    color: ui.surface.fg
                                    selectionColor: ui.highlight
                                    selectedTextColor: ui.surface.ink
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
                                        border.color: detail.value === modelData ? ui.surface.fg : (pickTint.containsMouse ? ui.muted : "transparent")
                                        border.width: 2
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 17
                                            height: 17
                                            radius: 9
                                            color: sampleTint.index === 0 ? ui.stroke : sampleTint.modelData
                                            OptionText { anchors.centerIn: parent; visible: sampleTint.index === 0; text: "A"; font.pixelSize: 11 }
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
                                color: current ? ui.surface.selected : tabHit.containsMouse ? ui.surface.hover : ui.surface.control
                                border.width: 1
                                border.color: current ? ui.surface.focus : ui.stroke
                                OptionText {
                                    anchors.centerIn: parent
                                    text: groupTab.modelData
                                    font.pixelSize: 11
                                    color: groupTab.current ? ui.surface.focus : ui.surface.fg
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
                                OptionText {
                                    x: 12
                                    y: 70
                                    width: 96
                                    height: 32
                                    text: sample.modelData
                                    color: sample.ink.fg
                                    font.pixelSize: 11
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
                        color: wallpaperHit.containsMouse ? ui.surface.hover : ui.surface.panel
                        border.color: ui.selected === "auto" ? ui.highlight : "transparent"
                        SettingsIcon {
                            x: 15; anchors.verticalCenter: parent.verticalCenter
                            width: ui.iconSize; height: ui.iconSize; kind: 33; strokeColor: ui.highlight
                        }
                        OptionText {
                            x: 52
                            y: 13
                            text: "Follow wallpaper"
                        }
                        OptionText {
                            x: 52
                            y: 35
                            text: ui.selected === "auto" ? "Automatic colors are selected" : "Selected palette  ·  " + ui.selected
                            color: ui.muted
                            font.weight: Font.Normal
                            font.pixelSize: 11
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
                                    color: (ui.stats.wallColors || ui.base)[modelData] || ui.highlight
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
                    spacing: 5
                    Repeater {
                        model: Catalog.entries
                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property bool onDesk: !!ui.layout[modelData[0]]
                            objectName: "widget-" + modelData[0]
                            width: 140; height: 56; radius: 13
                            color: onDesk ? Qt.alpha(ui.highlight,0.12) : choose.containsMouse ? ui.stroke : ui.surface.panel
                            border.width: onDesk ? 1 : 0
                            border.color: Qt.alpha(ui.highlight,0.5)
                            Emblem {
                                x: 13; y: 10; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                symbol: tile.modelData[2]
                                color: tile.onDesk ? ui.highlight : ui.muted
                            }
                            Emblem {
                                anchors.right: parent.right; anchors.rightMargin: 12; y: 11
                                width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                symbol: tile.onDesk ? "check" : "plus"
                                color: tile.onDesk ? ui.highlight : ui.muted
                            }
                            OptionText {
                                x: 13; y: 29; width: parent.width-22; height: 22
                                text: tile.modelData[1]
                                font.pixelSize: 12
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
                OptionText {
                    y: 375; height: 37; color: ui.muted; font.pixelSize: 12
                    text: ui.widgetCount + " of " + Catalog.entries.length + " on your desktop"
                }
                OptionButton {
                    objectName: "arrange"
                    x: 380; y: 375; width: 196; primary: true
                    enabled: ui.widgetCount > 0
                    title: "Arrange widgets"
                    onPressed: ui.arrange(true)
                }
            }
            Column {
                visible: ui.section === 18
                y: 113; width: 576; spacing: 10
                Rectangle {
                    width: parent.width; height: 60; radius: 14
                    color: ui.surface.panel
                    border.color: ui.stroke
                    Rectangle {
                        x: 12; width: 34; height: 34; radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: ui.surface.selected
                        Emblem {
                            anchors.centerIn: parent
                            font.pixelSize: 20
                            symbol: Catalog.entries[ui.styleWidgetIndex][2]
                            color: ui.activeWidgetStyle.color || ui.surface.focus
                        }
                    }
                    OptionText {
                        x: 56; height: parent.height
                        text: "Widget"
                    }
                    WidgetChoice {
                        objectName: "styleWidgetPicker"
                        x: 316; width: 245; anchors.verticalCenter: parent.verticalCenter
                        currentIndex: ui.styleWidgetIndex
                        model: Catalog.entries.map(row => row[1])
                        onActivated: index => ui.styleWidgetIndex = index
                        Accessible.name: "Widget"
                    }
                }
                Repeater {
                    model: [["color", "Accent color"], ["surface", "Tile background"]]
                    WidgetRow {
                        id: colorRow
                        required property var modelData
                        readonly property string field: modelData[0]
                        readonly property var fallback: field === "color" ? ui.accent : ui.surface.bg
                        height: 54
                        title: modelData[1]
                        Rectangle {
                            x: 316; width: 155; height: 34; radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            color: ui.surface.control
                            border.color: hexInput.activeFocus ? ui.surface.focus : ui.surface.line
                            Rectangle {
                                x: 9; width: 15; height: 15; radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: ui.activeWidgetStyle[colorRow.field] || colorRow.fallback
                            }
                            TextInput {
                                id: hexInput
                                objectName: colorRow.field === "color" ? "widgetAccentInput" : "widgetSurfaceInput"
                                x: 32; width: parent.width - 42; height: parent.height
                                font.family: "JetBrains Mono"; font.pixelSize: 12
                                color: ui.surface.fg
                                maximumLength: 7; selectByMouse: true
                                verticalAlignment: TextInput.AlignVCenter
                                validator: RegularExpressionValidator { regularExpression: /#?[0-9a-fA-F]{6}/ }
                                Accessible.name: colorRow.modelData[1]
                                readonly property string widgetKey: ui.styleWidget
                                onWidgetKeyChanged: if (activeFocus) ui.forceActiveFocus()
                                onVisibleChanged: if (!visible && focus) {
                                    if (activeFocus && ui.visible) ui.forceActiveFocus();
                                    else focus = false;
                                }
                                onTextEdited: if (acceptableInput)
                                    ui.setWidgetStyle(colorRow.field, "#" + text.slice(-6).toLowerCase())
                                onAccepted: ui.forceActiveFocus()
                                Keys.onEscapePressed: ui.forceActiveFocus()
                                Binding on text {
                                    value: ui.activeWidgetStyle[colorRow.field] || String(colorRow.fallback)
                                    when: !hexInput.activeFocus
                                    restoreMode: Binding.RestoreNone
                                }
                            }
                        }
                        OptionButton {
                            x: 477; width: 84; height: 34; anchors.verticalCenter: parent.verticalCenter
                            title: "Auto"
                            objectName: "widgetAuto-" + colorRow.field
                            enabled: !!ui.activeWidgetStyle[colorRow.field]
                            onPressed: {
                                ui.forceActiveFocus();
                                ui.setWidgetStyle(colorRow.field, undefined);
                            }
                        }
                    }
                }
                WidgetRow {
                    title: "Tile opacity"
                    LevelControl {
                        id: widgetOpacity
                        objectName: "widgetOpacitySlider"
                        x: 316; width: 119; anchors.verticalCenter: parent.verticalCenter
                        p: ui.surface
                        label: "Tile opacity"
                        showDetails: false
                        wheelEnabled: false
                        value: ui.activeWidgetStyle.opacity ?? ui.inheritedTileOpacity
                        onSetTo: percent => ui.setWidgetStyle("opacity", percent)
                    }
                    OptionText {
                        x: 440; width: 31; height: parent.height
                        horizontalAlignment: Text.AlignHCenter
                        text: Math.round(widgetOpacity.value) + "%"
                    }
                    OptionButton {
                        x: 477; width: 84; height: 34; anchors.verticalCenter: parent.verticalCenter
                        title: "Auto"
                        enabled: ui.activeWidgetStyle.opacity !== undefined
                        onPressed: ui.setWidgetStyle("opacity", undefined)
                    }
                }
                WidgetRow {
                    title: "Font"
                    WidgetChoice {
                        objectName: "widgetFontPicker"
                        x: 316; width: 245; anchors.verticalCenter: parent.verticalCenter
                        model: ["Default", "Inter", "Clarity City", "Bebas Neue", "JetBrains Mono", "Serif"]
                        currentIndex: Math.max(0, model.indexOf(ui.activeWidgetStyle.family))
                        onActivated: index => ui.setWidgetStyle("family", index ? model[index] : undefined)
                        Accessible.name: "Font"
                    }
                }
                Item {
                    width: parent.width; height: 37
                    OptionButton {
                        objectName: "stackedTime"
                        visible: ui.styleWidget === "digital"
                        width: 190; height: 37
                        title: ui.activeWidgetStyle.stacked ? "Use horizontal clock" : "Stack hours and minutes"
                        onPressed: ui.setWidgetStyle("stacked", ui.activeWidgetStyle.stacked ? undefined : true)
                    }
                    OptionButton {
                        width: 136; height: 37
                        anchors.right: parent.right
                        objectName: "widgetResetStyle"
                        title: "Reset style"
                        enabled: Object.keys(ui.activeWidgetStyle).length > 0
                        onPressed: {
                            ui.forceActiveFocus();
                            ui.setWidgetStyle();
                        }
                    }
                }
            }
            Item {
                id: weatherBox
                visible: ui.section === 16
                enabled: visible && !ui.saving
                y: 113; width: 576; height: 425
                Rectangle {
                    width: parent.width; height: 58; radius: 14
                    color: Qt.alpha(ui.highlight, 0.09)
                    Emblem {
                        x: 15; anchors.verticalCenter: parent.verticalCenter
                        symbol: "cloud-sun"; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: ui.highlight
                    }
                    OptionText {
                        objectName: "currentCity"
                        x: 48; width: 426; height: parent.height
                        font.pixelSize: 12
                        text: ui.homeCity === "Off" ? "No location" : ui.homeCity
                    }
                    OptionButton {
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
                    color: ui.surface.control
                    border.color: cityInput.activeFocus ? ui.surface.focus : ui.surface.line
                    Emblem {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        symbol: "search"; width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: ui.muted
                    }
                    OptionText {
                        x: 37; height: parent.height; text: "City or postal code"
                        visible: !cityInput.text; color: ui.muted; font.pixelSize: 11
                    }
                    TextInput {
                        id: cityInput
                        objectName: "cityQuery"
                        x: 37; width: parent.width-50; height: parent.height
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: design.font; font.pixelSize: 12
                        clip: true; selectByMouse: true; maximumLength: 110
                        color: ui.surface.fg; selectionColor: ui.highlight; selectedTextColor: ui.surface.ink
                        onAccepted: ui.searchCity(false)
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) {
                                ui.save(); e.accepted = true;
                            }
                        }
                    }
                }
                OptionButton {
                    objectName: "citySearch"; x: 378; y: 70; width: 94; height: 38
                    title: "Search"; primary: true; labelSize: 12
                    enabled: !ui.finding && cityInput.text.trim().length >= 2
                    onPressed: ui.searchCity(false)
                }
                OptionButton {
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
                        color: selected ? Qt.alpha(ui.highlight,0.14) : here.containsMouse ? ui.surface.line : ui.surface.panel
                        OptionText {
                            x: 14; width: 218; height: parent.height
                            font.pixelSize: 12
                            text: location.modelData.name
                        }
                        OptionText {
                            x: 242; width: parent.width-292; height: parent.height
                            font.pixelSize: 11; font.weight: Font.Normal
                            text: location.modelData.area || ""
                            color: ui.muted
                        }
                        Emblem {
                            anchors.right: parent.right; anchors.rightMargin: 15
                            anchors.verticalCenter: parent.verticalCenter
                            width: ui.iconSize; height: ui.iconSize; font.pixelSize: ui.iconSize; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: location.selected ? ui.highlight : ui.muted
                            symbol: location.selected ? "check" : "chevron-right"
                        }
                        Click { id: here; onClicked: ui.selectCity(location.modelData.value) }
                    }
                }
                OptionText {
                    y: placeList.y; height: 36; width: parent.width
                    visible: !ui.locations.length && !!text
                    font.pixelSize: 11; color: ui.muted
                    horizontalAlignment: Text.AlignHCenter
                    text: ui.finding ? "Searching…" : ui.locationHint
                }
            }
            Item {
                id: stage
                property real phase: 1
                NumberAnimation {
                    id: spaceDemo; target: stage; property: "phase"; from: 0; to: 1
                    duration: Motion.workspaceDuration(ui.draft); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide
                }
                objectName: "layoutPreview"
                visible: [17,4,12].includes(ui.section)
                y: 112; width: 576
                height: ui.section === 17 ? 258 : ui.section === 12 ? 184 : 128
                clip: true
                Rectangle { anchors.fill: parent; radius: 15; color: ui.surface.panel }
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
                    color: "transparent"; radius: 32; border.width: 16; border.color: ui.surface.bg
                }
            }
            Item {
                y: 385; width: 576; height: 162
                visible: ui.section === 17
                OptionText { height: 24; text: "Default layout"; font.pixelSize: 14 }
                OptionText {
                    height: 24; anchors.right: parent.right
                    text: "Super + Tab   ·   Next layout"; color: ui.muted; font.pixelSize: 11; font.weight: Font.Normal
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
                            color: chosen ? Qt.alpha(ui.highlight,0.115) : Qt.alpha(ui.surface.fg,selectMode.containsMouse ? 0.09 : 0.046)
                            border.width: 1
                            border.color: chosen ? Qt.alpha(ui.highlight,0.8) : ui.stroke
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            TileMap {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 22
                                width: 54; height: 35; gap: 3; rounding: 3
                                ink: preset.chosen ? ui.highlight : ui.surface.soft
                                layout: preset.modelData.toLowerCase()
                                scale: !design.quick ? 1 : selectMode.pressed ? 0.93 : selectMode.containsMouse ? 1.1 : 1
                                Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                            }
                            OptionText {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 70
                                text: preset.modelData; font.pixelSize: 12
                                color: preset.chosen ? ui.highlight : ui.surface.fg
                            }
                            SettingsIcon {
                                kind: 13; x: 111; y: 9; width: ui.iconSize; height: ui.iconSize
                                visible: preset.chosen; strokeColor: ui.highlight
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
                color: Qt.alpha(ui.surface.fg,0.042)
                readonly property int duration: Motion.panelDuration(ui.draft, ui.draft.edgeSpeed ?? 280)
                Repeater {
                    model: 2
                    AmbarPanel {
                        id: demoPane
                        required property int index
                        readonly property bool onLeft: index === 0
                        objectName: onLeft ? "leftPreview" : "rightPreview"
                        y: 14; height: parent.height-28
                        p: ui.surface
                        radius: 14
                        width: 222 * Motion.edgeScale(ui.width, ui.height - 61, ui.draft.edgeWidth ?? 41)
                        x: onLeft ? 12 : parent.width - width - 12
                        Behavior on width {
                            NumberAnimation { duration: sideDemo.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
                        }
                        AmbarPanelHeader {
                            x: 13; y: 8; width: parent.width - 2 * x
                            p: ui.surface
                            closable: false
                            glyph: demoPane.onLeft ? "notebook-pen" : "activity"
                            title: demoPane.onLeft ? qsTr("Notepad / Paint") : qsTr("Activity")
                            detail: demoPane.onLeft ? "Super + Alt + ←" : "Super + Alt + →"
                        }
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                            height: parent.height - 66; radius: 11
                            color: ui.surface.panel
                            border.color: Qt.alpha(ui.surface.line, 0.62)
                        }
                        Rectangle {
                            x: demoPane.onLeft ? -12 : parent.width + 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4; height: 42; radius: 2
                            visible: ui.draft.edgeStyle !== "keys"
                            opacity: ui.draft.edgeStyle === "hover" ? 0.25 : 0.85
                            color: ui.surface.focus
                        }
                    }
                }
            }
            Item {
                visible: ui.section === 19
                anchors.horizontalCenter: parent.horizontalCenter
                y: 288
                width: 276
                height: 116
                WidgetFinish {
                    anchors.fill: parent
                    surface: ui.surface.bg
                    accent: ui.accent
                    surfaceOpacity: (ui.draft.widgetOpacity ?? 82) / 100
                    gradientStrength: ui.draft.widgetGradient ?? 18
                    shadowStrength: ui.draft.widgetShadow ?? 20
                }
                Emblem {
                    x: 18; y: 15
                    symbol: "clock"
                    color: ui.accent
                    font.pixelSize: 19
                }
                Label {
                    x: 20; y: 44; height: 45
                    text: ui.timeLabel
                    color: ui.base.fg
                    font.family: "Inter Display"
                    font.pixelSize: 34
                    font.weight: Font.DemiBold
                }
            }
            Loader {
                id: workspaceDemo
                active: ui.section === 20
                y: 112; width: 576; height: 144
                sourceComponent: Rectangle {
                    radius: 17
                    color: ui.surface.control
                    AmbarSpaces {
                        id: example
                        objectName: "workspacePreview"
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 34
                        current: 3
                        restRoom: 380
                        allowDetails: false
                        apps: ({
                            1: {name: "Terminal", icon: ui.appIcons("utilities-terminal")},
                            3: {name: "Browser", icon: ui.appIcons("web-browser")},
                            5: {name: "Files", icon: ui.appIcons("system-file-manager")}
                        })
                        paletteData: ui.surface
                        options: ui.draft
                        onWorkspace: number => current = number
                    }
                    Label {
                        y: 91
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Click a workspace to preview the indicator"
                        color: ui.surface.dim
                        font.pixelSize: 12
                    }
                }
            }
            Column {
                id: rows
                width: 576
                y: workspaceDemo.active ? 270 : sideDemo.visible ? 284 : hero.visible ? hero.y + hero.height + 17 : stage.visible ? stage.y+stage.height+12 : 112
                Repeater {
                    model: ui.choices[ui.section]
                    Item {
                        id: field
                        enabled: keyName !== "pulse" || ui.draft.track !== false
                        opacity: enabled ? 1 : 0.4
                        required property var modelData
                        required property int index
                        readonly property string keyName: modelData[0]
                        readonly property bool swatch: keyName === "accent"
                        readonly property var values: modelData[3] || []
                        readonly property var labels: modelData[4] || []
                        readonly property var value: ui.draft[keyName]
                        height: ui.section === 4 ? 59 : ui.section === 0 ? 52 : ui.section === 12 ? 77 : 70
                        width: 576
                        Rectangle {
                            anchors.fill: parent; anchors.bottomMargin: 2
                            topLeftRadius: field.index === 0 ? 17 : 4
                            topRightRadius: topLeftRadius
                            bottomLeftRadius: field.index === ui.choices[ui.section].length - 1 ? 17 : 4
                            bottomRightRadius: bottomLeftRadius
                            color: ui.surface.panel
                        }
                        OptionText {
                            x: 16
                            y: (parent.height - 38) / 2
                            objectName: "optionTitle-" + field.keyName
                            width: parent.width - x - (field.slider ? 300 : options.visible ? options.width + 20 : 70)
                            text: field.modelData[1]
                            font.pixelSize: 13
                        }
                        OptionText {
                            x: 16
                            y: (parent.height - 38) / 2 + 21
                            width: parent.width - x - (field.slider ? 300 : options.visible ? options.width + 20 : 70)
                            text: field.swatch ? (field.value === "auto" ? (ui.selected === "auto" ? "Follow the wallpaper" : "From " + ui.selected) : (field.labels[field.values.indexOf(field.value)] || field.value || "Custom") + "  ·  Fixed shell accent") : field.modelData[2]
                            font.pixelSize: 11
                            font.weight: Font.Normal
                            color: ui.muted
                        }
                        readonly property bool slider: ["edgeWidth","volumeStep"].includes(keyName)
                        Item {
                            visible: field.slider
                            anchors.right: parent.right; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 280; height: 40
                            LevelControl {
                                id: trackBar
                                objectName: field.keyName + "Slider"
                                width: 196
                                anchors.verticalCenter: parent.verticalCenter
                                p: ui.surface
                                label: field.modelData[1]
                                showDetails: false
                                wheelEnabled: false
                                to: Math.max(0, field.values.length - 1)
                                value: Math.max(0, field.values.indexOf(field.value))
                                onSetTo: index => ui.setOption(field.keyName, field.values[index])
                            }
                            OptionText {
                                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                text: field.labels[Math.round(trackBar.value)] || ""
                            }
                        }
                        Row {
                            id: options
                            visible: !field.slider && field.values.length > 0
                            anchors.right: parent.right; anchors.rightMargin: 10
                            y: (parent.height - 34) / 2
                            spacing: field.swatch ? 10 : 4
                            Repeater {
                                model: field.values
                                Rectangle {
                                    id: option
                                    required property var modelData
                                    required property int index
                                    readonly property bool chosen: field.value === modelData
                                    objectName: field.keyName + index
                                    width: field.swatch ? (index === 0 ? 66 : 32) : Math.max(48, choiceName.implicitWidth + 21)
                                    height: 34
                                    radius: 17
                                    scale: choiceHit.pressed && design.quick ? 0.94 : 1
                                    Behavior on scale { NumberAnimation { duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                                    Behavior on color { ColorAnimation { duration: design.quick } }
                                    color: field.swatch ? "transparent" : chosen ? ui.surface.selected : choiceHit.containsMouse ? ui.surface.hover : "transparent"
                                    border.width: field.swatch && (chosen || choiceHit.containsMouse) ? 2 : 0
                                    border.color: chosen ? ui.highlight : ui.muted
                                    Rectangle {
                                        visible: field.swatch
                                        anchors.centerIn: parent
                                        width: parent.width - 8
                                        height: 26
                                        radius: 13
                                        color: !field.swatch || option.index === 0 ? ui.surface.panel : option.modelData
                                        SettingsIcon {
                                            visible: option.chosen && option.index !== 0; anchors.centerIn: parent
                                            width: ui.iconSize; height: ui.iconSize; kind: 13; strokeColor: ui.surface.bg
                                        }
                                    }
                                    OptionText {
                                        id: choiceName
                                        objectName: "optionChoice-" + field.keyName + option.index
                                        anchors.centerIn: parent
                                        text: field.labels[option.index]
                                        visible: !field.swatch || option.index === 0
                                        color: !field.swatch && option.chosen ? ui.surface.focus : ui.surface.soft
                                        font.pixelSize: 11
                                    }
                                    Click {
                                        id: choiceHit
                                        Accessible.name: field.modelData[1] + ", " + choiceName.text
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checked: option.chosen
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
                            color: field.value ? ui.highlight : ui.surface.control
                            border.width: 1
                            border.color: field.value ? ui.highlight : ui.surface.line
                            Behavior on color { ColorAnimation { duration: design.quick } }
                            Rectangle {
                                width: 19
                                height: 19
                                radius: 10
                                y: 3
                                x: field.value ? 22 : 3
                                color: field.value ? ui.surface.ink : ui.surface.dim
                                Emblem {
                                    anchors.centerIn: parent
                                    visible: !!field.value
                                    symbol: "check"; color: ui.highlight; font.pixelSize: 12
                                }
                                Behavior on x {
                                    NumberAnimation {
                                        duration: Motion.duration(ui.draft, 150, 155)
                                    }
                                }
                            }
                            Click {
                                Accessible.role: Accessible.CheckBox
                                Accessible.name: field.modelData[1]
                                Accessible.checked: !!field.value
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
            Emblem {
                symbol: ui.dirty ? "circle-dot" : "check"
                x: 1; y: 583; color: ui.dirty ? ui.highlight : ui.muted
                font.pixelSize: 17
            }
            Label {
                x: 26
                y: 574
                height: 37
                width: 289
                text: ui.errorText || (ui.saving ? "Saving…" : ui.dirty ? "Unsaved changes" : "All changes saved")
                color: ui.errorText || ui.dirty ? ui.highlight : ui.muted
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
                colors: ui.surface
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
