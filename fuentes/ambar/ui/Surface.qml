pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "AmbarInk.js" as Ink
import "Motion.js" as Motion

Item {
    id: desk
    property var stats: ({})
    property var cards: []
    property bool activeBar: true
    property int volume: stats.volume ?? -1
    property bool muted: !!stats.muted
    property var prefs: ({})
    readonly property int motionTime: Motion.duration(prefs, 360, 340)
    readonly property int notchTime: motionTime === 0 ? 0 : prefs.economy ? 210
        : prefs.motion === 220 ? 300 : prefs.motion === 520 ? 440 : 365
    readonly property int sideTime: Motion.panelDuration(prefs, prefs.edgeSpeed ?? 280)
    readonly property int trayTime: Motion.panelDuration(prefs, prefs.drawerSpeed ?? 320)
    readonly property int wallTime: Motion.wallDuration(prefs)
    readonly property string launcherEffect: prefs.launcherMotion || "rise"
    readonly property string panelEffect: prefs.panelEffect || "glide"
    signal settingsRequested(int section)
    signal drawerRequested
    onMotionTimeChanged: {
        if (motionTime === 0) {
            revealAnimation.stop();
            paneAnimation.stop();
            reveal = notched ? 1 : 0;
            paneProgress = 1;
        }
    }
    readonly property bool recording: (stats.recording || 0) > 0
    property string weather: ""
    readonly property var themeColors: prefs.accent && prefs.accent !== "auto"
        ? Object.assign({}, baseColors, {amber: prefs.accent}) : baseColors
    readonly property var p: Ink.material(themeColors, prefs)
    readonly property var statusTheme: stats.theme
    readonly property var baseColors: Ink.palette(statusTheme)
    property var now: new Date()
    property int current: 1
    readonly property bool showWorkspaceIcons: prefs.workspaceIcons !== false
    property var workspaceApps: ({})
    property string layoutName: "Grid"
    property string song: ""
    property var levels: []
    property string artist: ""
    property string cover: ""
    property bool playing: false
    property bool hasPlayer: playing || !!song
    property bool canSeek: hasPlayer
    property bool canPrevious: hasPlayer
    property bool canNext: hasPlayer
    property bool canToggle: hasPlayer
    property real position: 0
    property real duration: 0
    property var bridge: null
    property Item dockHost: null
    readonly property real hitBottom: notch.y + notch.height
    readonly property real contentHeight: 518
    readonly property real launcherHeight: 434
    readonly property real contentWidth: 720
    property bool liveMode: false
    property bool scanning: false
    property int page: -1
    readonly property var validPages: [-1, 0, 2, 4, 7, 8, 9]
    property string osd: ""
    readonly property string identity: prefs.username !== false && stats.user
        ? stats.user + (stats.host ? "@" + stats.host : "") : ""
    readonly property bool showTrack: prefs.track !== false && playing
    readonly property string caption: showTrack ? (song || artist || qsTr("Playing")) : identity || "Ambar"
    readonly property bool powerMenu: page === 9
    readonly property bool recordMenu: page === 8
    readonly property bool headerMenu: page === 8 || page === 9
    readonly property bool panelOpen: page === 0 || page === 7 || page === 8 || page === 9
    function captureScreen(region) {
        if (recording) launch("record-stop");
        else launch("record", region ? "region-audio" : "screen-audio");
    }
    readonly property bool panelRaised: panelOpen || reveal > 0
    readonly property bool launcher: page === 7
    readonly property var powerActions: [
        ["lock-keyhole", "Lock", "lock"],
        ["log-out", "Log out", "logout"],
        ["rotate-ccw", "Restart", "reboot"],
        ["power", "Shut down", "poweroff"]
    ]
    property int powerChoice: 0
    property bool confirmPower: false
    function pickPower(index) {
        if (index !== powerChoice) confirmPower = false;
        powerChoice = index;
    }
    function togglePower(choice = 0) {
        if (powerMenu && powerChoice === choice && !confirmPower) {
            open(-1);
            return;
        }
        open(9);
        confirmPower = false;
        pickPower(choice);
    }
    function activatePower() {
        if (powerChoice === 0 || confirmPower) launch("session-confirm", powerActions[powerChoice][2]);
        else {
            confirmPower = true;
            disarmPower.restart();
        }
    }
    Timer { id: disarmPower; interval: 6000; onTriggered: desk.confirmPower = false }
    signal levelAdjustment(string kind, bool adjusting)
    property var appEntries: []
    property var appIcons: name => name
    signal appRequested(var entry)
    property string query: ""
    property int selected: 0
    readonly property bool expanded: page === 0 || page === 2 || page === 7
    property real reveal: 0
    readonly property bool inMotion: revealAnimation.running || dockAnimation.running || paneAnimation.running || widthAnimation.running
    readonly property bool notched: page === 0 || launcher
    property int notchPage: 0
    property real paneProgress: 1
    readonly property bool docked: page === 2 || galleryReveal > 0
    readonly property real headerReveal: reveal
    readonly property bool galleryReady: !!bottomGallery.parent && bottomGallery.parent.width > 0 && bottomGallery.parent.height > 0
    property real galleryReveal: page === 2 && galleryReady ? 1 : 0
    property var deferredCards: null
    onGalleryRevealChanged: {
        if (deferredCards && (galleryReveal === 1 || galleryReveal === 0)) {
            const batch = deferredCards;
            deferredCards = null;
            replaceCards(batch);
        }
    }
    Behavior on galleryReveal {
        NumberAnimation {
            id: dockAnimation
            duration: Math.min(265, desk.motionTime)
            easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide
        }
    }
    onPageChanged: {
        if (page === 0 || page === 7) {
            if (notchPage !== page && reveal > 0.9 && motionTime > 0
                && !(page === 7 && launcherEffect === "off")) {
                paneAnimation.restart();
            } else {
                paneAnimation.stop();
                paneProgress = 1;
            }
            notchPage = page;
        }
        closeLayouts();
        confirmPower = false;
        powerChoice = 0;
    }
    onNotchedChanged: {
        const goal = notched ? 1 : 0;
        const animated = !(launcherEffect === "off" && (goal ? launcher : notchPage === 7));
        Motion.retarget(revealAnimation, reveal, goal, animated ? notchTime * (goal ? 1 : 0.87) : 0);
    }
    NumberAnimation {
        id: revealAnimation
        objectName: "revealAnimation"
        target: desk
        property: "reveal"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.36, 0.02, 0.4, 1, 1, 1]
    }
    NumberAnimation {
        id: paneAnimation
        target: desk
        property: "paneProgress"
        from: 0.24
        to: 1
        duration: Math.min(175, desk.motionTime)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
    }
    readonly property bool opening: notched || reveal > 0 || docked
    readonly property var matches: cards.filter(x => !!x.live === liveMode && (!query || x.name.toLowerCase().includes(query.toLowerCase())))
    readonly property real preferredWidth: Math.min(contentWidth, Math.max(1, width - 276),
        width >= 1024 ? width - 450 : Math.min(574, width * 0.64))
    readonly property real full: Math.max(1, Math.floor(Math.min(preferredWidth, (height - 1) * contentWidth / contentHeight) / 2) * 2)
    readonly property int restRoom: Math.max(0, Math.floor((width - notch.maxHeader) / 2) - 36)
    readonly property int compactRoom: Math.max(0, Math.floor((width - full) / 2) - 36)
    readonly property real foldProgress: notch.spread
    readonly property real sideRoom: restRoom + (compactRoom - restRoom) * foldProgress
    readonly property Item layoutRegion: layouts
    property bool layoutExpanded: false
    function closeLayouts() {
        layoutDelay.stop();
        layoutLeave.stop();
        layoutExpanded = false;
    }
    Timer { id: layoutDelay; interval: 115; onTriggered: desk.layoutExpanded = true }
    Timer {
        id: layoutLeave
        interval: 185
        onTriggered: if (!menuHover.hovered && !east.overSelector) desk.closeLayouts()
    }
    onActiveBarChanged: if (!activeBar) closeLayouts()
    readonly property bool silent: muted || volume === 0
    readonly property string netIcon: stats.link === "wifi" ? "wifi" : stats.link === "lan" ? "ethernet-port" : "wifi-off"
    readonly property string bat: stats.pct >= 0 ? stats.pct + "%" : ""
    readonly property string batIcon: stats.status === "Charging" ? "battery-charging" : stats.pct >= 85 ? "battery-full" : stats.pct >= 58 ? "battery-medium" : stats.pct >= 31 ? "battery-low" : stats.pct >= 0 ? "battery" : "plug"
    readonly property string audioIcon: silent ? "volume-x" : "volume-2"
    signal invoke(string name, string arg)
    signal workspace(int number)
    signal media(string action, real value)
    signal scan(bool resume)
    function open(tab) {
        if (!validPages.includes(tab)) return;
        if (tab === 4) {
            page = -1;
            drawerRequested();
            return;
        }
        const resume = galleryReveal > 0 && cards.length > 0;
        if (tab === 2 && !resume) switchLibrary(!!stats.live);
        page = tab;
        if (tab === 2) {
            scan(resume);
            Qt.callLater(() => { if (desk && desk.page === 2 && bottomGallery) bottomGallery.forceActiveFocus(); });
        } else if (tab === 7) {
            appLauncher.activateSearch();
        } else if (tab >= 0) forceActiveFocus();
    }
    function toggle(tab) {
        open(page === tab ? -1 : tab);
    }
    function launch(a, b) {
        open(-1);
        invoke(a, b || "");
    }
    function showOsd(t) {
        if (prefs.feedback === 0)
            return;
        osd = t;
        reset.restart();
    }
    function step(k) {
        if (!matches.length) return;
        const from = filmstrip.offset;
        selected = ((selected + k) % matches.length + matches.length) % matches.length;
        if (filmstrip.visible) filmstrip.moveFrom(from, k);
    }
    function replaceCards(next) {
        if (cards.length && galleryReveal > 0 && galleryReveal < 1) {
            deferredCards = next;
            return;
        }
        if (next.length === cards.length && next.every((item,i) =>
            item.path === cards[i].path && item.image === cards[i].image)) return;
        const path = matches[selected]?.path ?? stats.path;
        cards = next;
        selected = Math.max(0, matches.findIndex(item => item.path === path));
    }
    function applyCard(i) {
        if (matches[i])
            launch("choose", matches[i].path);
    }
    Timer {
        id: reset
        interval: desk.prefs.feedback || 1350
        onTriggered: desk.osd = ""
    }
    Keys.onPressed: event => keyPress(event)
    function switchLibrary(live) {
        liveMode = live;
        query = "";
        selected = Math.max(0, matches.findIndex(item => item.path === stats.path));
    }
    function keyPress(event) {
        if (layoutExpanded && event.key === Qt.Key_Escape) {
            closeLayouts();
            event.accepted = true;
            return;
        }
        if (recordMenu) {
            if (event.key === Qt.Key_Escape) open(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (!event.isAutoRepeat) captureScreen(false);
            } else return;
            event.accepted = true;
            return;
        }
        if (powerMenu) {
            if (event.key === Qt.Key_Escape) {
                if (confirmPower) confirmPower = false;
                else open(-1);
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) pickPower((powerChoice + 3) % 4);
            else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) pickPower((powerChoice + 1) % 4);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (!event.isAutoRepeat) activatePower();
            } else return;
            event.accepted = true;
            return;
        }
        if (!expanded) return;
        if (event.key === Qt.Key_Escape)
            open(-1);
        else if (page === 2 && event.key === Qt.Key_Tab)
            switchLibrary(!liveMode);
        else if (page === 2) {
            if (event.key === Qt.Key_Right || event.key === Qt.Key_Down)
                step(1);
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up)
                step(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                applyCard(selected);
            else if (event.key === Qt.Key_Backspace) {
                query = query.slice(0, -1);
                selected = 0;
            } else if (event.text && event.text.charCodeAt(0) >= 32 && query.length < 26) {
                query += event.text;
                selected = 0;
            }
        } else if (page === 0 && event.key === Qt.Key_Space)
            media("play", 0);
        else return;
        event.accepted = true;
    }

    MouseArea {
        anchors.fill: parent
        visible: desk.panelOpen
        acceptedButtons: Qt.AllButtons
        onClicked: desk.open(-1)
    }
    AmbarSpaces {
        paletteData: desk.p
        options: desk.prefs
        current: desk.current
        apps: desk.workspaceApps
        restRoom: desk.restRoom
        compactRoom: desk.compactRoom
        foldProgress: desk.foldProgress
        folding: desk.expanded || desk.inMotion
        allowDetails: desk.activeBar && !desk.panelRaised && !desk.docked && !desk.layoutExpanded
        onWorkspace: number => desk.workspace(number)
    }
    AmbarStatus {
        id: east
        desk: parent
        onLayoutEntered: {
            layoutLeave.stop();
            if (!east.desk.layoutExpanded) layoutDelay.restart();
        }
        onLayoutExited: {
            layoutDelay.stop();
            layoutLeave.restart();
        }
        onRequestLayouts: {
            layoutDelay.stop();
            east.desk.layoutExpanded = true;
        }
    }

    Rectangle {
        id: layouts
        objectName: "layoutPicker"
        z: 5
        width: desk.sideRoom < 110 ? 94 : 106; height: width; radius: 19
        transform: Translate { y: -5 * (1 - layouts.opacity) }
        x: Math.round(Math.min(desk.width - width - 11, Math.max(
            desk.notched ? notch.x + notch.width + 6 : 0,
            east.x + east.selectorCenter - width / 2)))
        y: 48
        color: desk.p.bg
        border.width: 1; border.color: desk.p.line
        visible: opacity > 0
        enabled: desk.layoutExpanded
        opacity: desk.layoutExpanded ? 1 : 0
        transformOrigin: Item.TopLeft
        scale: 0.96 + 0.04 * opacity
        Behavior on opacity { NumberAnimation { duration: Math.min(110, desk.motionTime); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide } }
        HoverHandler {
            id: menuHover
            onHoveredChanged: {
                if (hovered) layoutLeave.stop();
                else layoutLeave.restart();
            }
        }
        MouseArea { anchors.fill: parent }
        Repeater {
            model: ["grid", "master", "dwindle", "monocle"]
            Rectangle {
                id: cell
                required property int index
                required property string modelData
                objectName: "layoutOption-" + modelData
                x: 8 + index % 2 * (width + 2)
                y: 8 + Math.floor(index / 2) * (height + 2)
                width: (layouts.width - 18) / 2; height: width; radius: 12
                readonly property bool selected: desk.layoutName.toLowerCase() === modelData
                color: selected ? desk.p.amber : tileHit.containsMouse ? desk.p.line : desk.p.panel
                Accessible.role: Accessible.Button
                Accessible.name: modelData
                Accessible.selected: selected
                Accessible.onPressAction: choose()
                function choose() {
                    desk.closeLayouts();
                    desk.invoke("layout", modelData);
                }
                TileMap {
                    objectName: "layoutIcon-" + cell.modelData
                    width: 22; height: 18
                    anchors.centerIn: parent
                    layout: cell.modelData
                    ink: cell.selected ? desk.p.bg : desk.p.fg
                }
                NotchHit { id: tileHit; onClicked: cell.choose() }
            }
        }
    }
    Item {
        id: notch
        x: (desk.width - width) / 2
        objectName: "notch"
        readonly property int maxHeader: Math.min(264, Math.max(72, desk.width - 180))
        readonly property int extras: (desk.showTrack ? musicPulse.width + 6 : 0)
            + (statusBadge.text ? statusBadge.width + 6 : 0) + (desk.recording ? 22 : 0)
        readonly property int headerPadding: 42
        readonly property real textLimit: Math.min(desk.showTrack ? 176 : 168,
            Math.max(0, maxHeader - headerPadding - extras))
        readonly property real textWidth: Math.min(textLimit, captionSize.advanceWidth)
        readonly property real targetWidth: desk.powerMenu ? maxHeader : desk.recordMenu ? 96
            : Math.min(maxHeader, Math.max(124, 2 * Math.ceil((textWidth + headerPadding + extras) / 2)))
        property real closedWidth: targetWidth
        property real captureProgress: desk.recordMenu ? 1 : 0
        Behavior on captureProgress {
            enabled: desk.motionTime > 0
            NumberAnimation {
                duration: Math.min(desk.notchTime, 185)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.curve
            }
        }
        TextMetrics {
            id: captionSize
            font: identityLabel.font
            text: desk.caption
        }
        property real pageHeight: desk.notchPage === 7 ? desk.launcherHeight : desk.contentHeight
        readonly property string effect: desk.prefs.notchEffect || "drop"
        readonly property real arc: desk.reveal * (1-desk.reveal)
        readonly property real spreadEnd: effect === "fold" ? 0.70 : effect === "spring" ? 0.79
            : effect === "bloom" ? 0.83 : effect === "expand" ? 0.87 : effect === "float" ? 0.92 : 0.96
        readonly property real spread: 1 - Math.pow(1 - Math.min(1, desk.reveal / spreadEnd), 2)
        readonly property real depth: desk.reveal - arc * (effect === "fold" ? 0.32 : effect === "float" ? 0.20 : 0)
        width: closedWidth + (desk.full - closedWidth) * spread
        height: 40 + (pageHeight * desk.full / desk.contentWidth - 40)*depth
        Behavior on closedWidth {
            enabled: desk.motionTime > 0
            NumberAnimation {
                id: widthAnimation
                duration: Math.min(desk.motionTime, 165)
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
            }
        }
        Behavior on pageHeight {
            enabled: desk.notched && desk.headerReveal > 0.01 && desk.motionTime > 0
            NumberAnimation {
                duration: desk.launcher && desk.launcherEffect === "off" ? 0 : Math.round(desk.motionTime * 0.9)
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
            }
        }
        Rectangle {
            id: outline
            objectName: "notchSilhouette"
            anchors.fill: parent
            color: desk.p.bg
            bottomLeftRadius: Math.min(height / 2, width / 3, 24)
            bottomRightRadius: bottomLeftRadius
            antialiasing: true
            Repeater {
                model: 2
                Shape {
                    id: shoulder
                    required property int index
                    x: index ? outline.width - 1 : -18
                    width: 19; height: 18
                    transform: Scale { origin.x: 9.5; xScale: shoulder.index ? -1 : 1 }
                    antialiasing: true
                    preferredRendererType: GraphicsInfo.api === GraphicsInfo.Software ? Shape.GeometryRenderer : Shape.CurveRenderer
                    ShapePath {
                        fillColor: outline.color
                        strokeColor: "transparent"
                        strokeWidth: 0
                        startX: 0; startY: 0
                        PathCubic {
                            control1X: 10.44; control1Y: 0
                            control2X: 18; control2Y: 7.56
                            x: 18; y: 18
                        }
                        PathLine { x: 19; y: 18 }
                        PathLine { x: 19; y: 0 }
                        PathLine { x: 0; y: 0 }
                    }
                }
            }
        }
        Item {
            objectName: "notchHeader"
            z: 2
            x: (notch.width - width) / 2
            width: Math.min(notch.width, Math.max(notch.closedWidth, notch.targetWidth))
            height: 40
            clip: true
            opacity: 1 - Motion.fade(desk.headerReveal, 0.01, 0.22)
            visible: opacity > 0
            enabled: !desk.expanded && opacity > 0.5
            Row {
                anchors.centerIn: parent
                opacity: desk.powerMenu ? 0 : 1 - Motion.fade(notch.captureProgress, 0, 0.37)
                visible: opacity > 0
                spacing: 6
                Row {
                    id: musicPulse
                    objectName: "notchSpectrum"
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    spacing: 2
                    visible: desk.showTrack
                    function peak(index) {
                        const values = desk.levels;
                        const start = Math.floor(index * values.length / 5);
                        const end = Math.floor((index + 1) * values.length / 5);
                        let maximum = 0;
                        for (let i = start; i < end; ++i)
                            maximum = Math.max(maximum, values[i]);
                        return maximum;
                    }
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            objectName: "notchBand" + index
                            width: 2
                            height: 3 + 15 * musicPulse.peak(index)
                            radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            color: desk.p.amber
                            Behavior on height {
                                enabled: musicPulse.visible && desk.motionTime > 0
                                    && desk.prefs.pulse !== false && !desk.prefs.economy
                                NumberAnimation { duration: 50 }
                            }
                        }
                    }
                }
                NotchLabel {
                    id: identityLabel
                    paletteData: desk.p
                    objectName: "notchIdentity"
                    width: Math.min(implicitWidth, notch.textLimit,
                        Math.max(0, notch.closedWidth - notch.headerPadding - notch.extras))
                    visible: !!text
                    height: 38
                    font.family: "Clarity City"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    text: desk.caption
                    color: desk.prefs.clockTint && desk.prefs.clockTint !== "auto" ? desk.prefs.clockTint : desk.p.fg
                }
                NotchLabel {
                    paletteData: desk.p
                    id: statusBadge
                    objectName: "statusBadge"
                    height: 38
                    font.weight: Font.Medium
                    font.pixelSize: 12
                    color: desk.p.soft
                    text: desk.osd
                    visible: !!text
                    width: Math.min(implicitWidth, 104)
                }
                NotchIcon {
                    objectName: "recordBadge"
                    paletteData: desk.p
                    visible: desk.recording
                    width: 16; height: 38
                    symbol: "circle-dot"
                    font.pixelSize: 16
                    color: desk.p.coral
                }
            }
            Rectangle {
                id: recordAction
                objectName: "recordMenu"
                opacity: desk.powerMenu ? 0 : Motion.fade(notch.captureProgress, 0.37, 1)
                visible: opacity > 0
                enabled: desk.recordMenu
                scale: 0.82 + 0.18 * opacity
                anchors.centerIn: parent
                width: Math.min(76, parent.width - 12)
                height: 32
                radius: 13
                color: captureHit.containsMouse ? desk.p.panel : "transparent"
                Accessible.role: Accessible.Button
                Accessible.name: desk.recording ? "Stop and save recording" : "Record screen with system audio"
                Accessible.onPressAction: desk.captureScreen(false)
                NotchIcon {
                    anchors.centerIn: parent
                    paletteData: desk.p
                    symbol: desk.recording ? "square" : "circle-dot"
                    color: desk.recording ? desk.p.coral : desk.p.fg
                    font.pixelSize: 22
                }
                NotchHit {
                    id: captureHit
                    objectName: "recordHit"
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => desk.captureScreen(event.button === Qt.RightButton)
                }
            }
            NotchHit {
                id: headerHit
                objectName: "headerHit"
                visible: !desk.headerMenu
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: e => e.button === Qt.MiddleButton ? desk.media("play", 0) : desk.open(e.button === Qt.RightButton ? 2 : 0)
                onWheel: e => desk.invoke(e.angleDelta.y > 0 ? "up" : "down", "")
            }
            Item {
                objectName: "powerMenu"
                visible: desk.powerMenu
                anchors.centerIn: parent
                width: 238; height: 30
                scale: Math.min(1, (parent.width - 14) / width)
                Row {
                    visible: !desk.confirmPower
                    spacing: 6
                    Repeater {
                        model: desk.powerActions
                        NotchButton {
                            required property int index
                            required property var modelData
                            objectName: "powerAction" + index
                            paletteData: desk.p
                            motionTime: desk.motionTime
                            glyph: modelData[0]
                            Accessible.name: modelData[1]
                            width: 44; height: 30; iconSize: 17
                            primary: desk.powerChoice === index
                            onPressed: { desk.pickPower(index); desk.activatePower(); }
                        }
                    }
                }
                NotchButton {
                    objectName: "confirmPower"
                    visible: desk.confirmPower
                    paletteData: desk.p
                    motionTime: desk.motionTime
                    width: 194; height: 30; iconSize: 16
                    glyph: desk.powerActions[desk.powerChoice][0]
                    label: desk.powerActions[desk.powerChoice][1] + "?"
                    danger: true
                    onPressed: desk.activatePower()
                }
                NotchButton {
                    objectName: "cancelPower"
                    anchors.right: parent.right
                    paletteData: desk.p
                    motionTime: desk.motionTime
                    Accessible.name: desk.confirmPower ? "Cancel" : "Close"
                    glyph: "x"; width: 38; height: 30; iconSize: 16
                    onPressed: { if (desk.confirmPower) desk.confirmPower = false; else desk.open(-1); }
                }
            }
        }
        Item {
            objectName: "notchViewport"
            anchors.fill: parent
            clip: true
            visible: desk.notched || desk.reveal > 0
            enabled: desk.notched
            MouseArea {
                anchors.fill: parent
            }
            Item {
                id: aperture
                objectName: "notchAperture"
                readonly property real fit: desk.full / desk.contentWidth
                anchors.fill: parent
                anchors.leftMargin: 16 * fit
                anchors.rightMargin: 16 * fit
                anchors.topMargin: 14 * fit
                anchors.bottomMargin: 14 * fit
                clip: true
                Item {
                    id: notchContent
                    width: desk.contentWidth - 32
                    height: (desk.notchPage === 7 ? desk.launcherHeight : desk.contentHeight) - 28
                    scale: aperture.fit
                    transformOrigin: Item.TopLeft
                    x: desk.notchPage === 7 ? 0 : (aperture.width - width * scale) / 2
                    opacity: desk.paneProgress * (desk.notchPage === 7
                        ? Motion.fade(desk.headerReveal, 0.29, 0.76)
                        : Motion.fade(desk.headerReveal, 0.07, 0.42))
                    transform: Translate {
                        y: desk.notchPage === 7
                            ? (desk.launcherEffect === "rise" ? 9 * (1 - desk.headerReveal * desk.paneProgress) : 0)
                            : 6 * (1 - desk.paneProgress)
                    }

                    NotchOverview {
                        objectName: "notchOverview"
                        anchors.fill: parent
                        controller: desk
                        edgeInset: Math.max(0, (width - aperture.width / aperture.fit) / 2)
                        visible: desk.notchPage === 0
                        enabled: desk.page === 0 && desk.headerReveal > 0.62
                    }
                    Apps {
                        id: appLauncher
                        objectName: "launcherPanel"
                        anchors.fill: parent
                        visible: desk.notchPage === 7
                        enabled: desk.launcher
                        focus: desk.launcher
                        p: desk.p
                        prefs: desk.prefs
                        entries: desk.appEntries
                        icons: desk.appIcons
                        onOpenEntry: entry => desk.appRequested(entry)
                        onDismiss: desk.open(-1)
                    }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.min(36, parent.height)
                    opacity: 1 - Motion.fade(desk.reveal, 0.90, 1)
                    visible: opacity > 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(desk.p.bg, 0) }
                        GradientStop { position: 1; color: desk.p.bg }
                    }
                }
            }
        }
    }
    Rectangle {
        id: bottomGallery
        objectName: "bottomGallery"
        parent: desk.dockHost || desk
        visible: desk.docked
        enabled: desk.page === 2
        focus: desk.page === 2
        Keys.onPressed: event => desk.keyPress(event)
        width: 768
        height: 280
        readonly property real fit: Math.max(0.1, Math.min(desk.prefs.wallGallery === "carousel" ? 0.83 : 0.94,(parent.width-36)/width,(parent.height-12)/height))
        transformOrigin: Item.Bottom
        scale: fit
        x: (parent.width-width)/2
        y: parent.height - height
        transform: Translate { y: 34 * bottomGallery.fit * (1 - desk.galleryReveal) }
        opacity: desk.galleryReveal
        topLeftRadius: 28
        topRightRadius: 28
        color: Qt.alpha(desk.p.bg,0.97)
        MouseArea { anchors.fill: parent }
        NotchLabel {
            paletteData: desk.p
            x: 25; y: 12; height: 36
            width: tabsBox.x - x - 14; font.bold: true; font.pixelSize: 17
            text: desk.query ? "Search    " + desk.query : "Wallpapers"
        }
        Rectangle {
            id: tabsBox
            objectName: "galleryTabs"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 11; width: 204; height: 38; radius: 19
            color: desk.p.panel
            Rectangle {
                x: desk.liveMode ? 102 : 3; y: 3
                width: 99; height: 32; radius: 16
                color: desk.p.amber
                Behavior on x {
                    enabled: desk.galleryReveal > 0.9 && desk.motionTime > 0
                    NumberAnimation { duration: Math.min(desk.motionTime,190); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
                }
            }
            Row {
                anchors.centerIn: parent
                Repeater {
                    model: ["Pictures", "Live"]
                    NotchLabel {
                        paletteData: desk.p
                        id: libraryTab
                        required property int index
                        required property string modelData
                        objectName: index === 0 ? "picturesTab" : "liveTab"
                        readonly property bool chosen: desk.liveMode === (index === 1)
                        width: 99; height: 32
                        text: modelData
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData
                        Accessible.selected: chosen
                        color: chosen ? desk.p.bg : tabHit.containsMouse ? desk.p.amber : desk.p.fg
                        Behavior on color { ColorAnimation { duration: Math.min(desk.motionTime,125) } }
                        NotchHit { id: tabHit; onClicked: desk.switchLibrary(libraryTab.index === 1) }
                    }
                }
            }
        }
        NotchLabel {
            paletteData: desk.p
            anchors.right: folderButton.left; anchors.rightMargin: 16
            y: 12; height: 36; width: 124
            horizontalAlignment: Text.AlignRight; color: desk.p.dim
            text: desk.matches.length ? (desk.selected+1)+"  /  "+desk.matches.length : ""
        }
        NotchButton {
            paletteData: desk.p
            motionTime: desk.motionTime
            id: folderButton
            objectName: "galleryFolder"
            anchors.right: parent.right; anchors.rightMargin: 22
            y: 13; width: 126; height: 34; radius: 15
            label: "Open folder"; glyph: "folder-open"
            onPressed: desk.launch(desk.liveMode ? "live-folder" : "folder")
        }
        Row {
            visible: desk.prefs.wallGallery === "grid" && desk.docked
            anchors.horizontalCenter: parent.horizontalCenter
            y: 62
            spacing: 10
            Repeater {
                model: 3
                Rectangle {
                    id: tile
                    required property int index
                    property int pos: Math.floor(desk.selected / 3) * 3 + index
                    property var info: desk.matches[pos] || null
                    property bool active: desk.selected === pos
                    visible: !!info
                    width: 194
                    height: 207
                    radius: 17
                    color: active ? desk.p.amber : desk.p.panel
                    Rectangle {
                        id: frame
                        x: 5
                        y: 5
                        width: 184
                        height: 142
                        color: desk.p.line
                        radius: 14
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: visible && desk.docked ? (tile.info?.image || "") : ""
                            sourceSize.width: 260
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        NotchLabel {
                            paletteData: desk.p
                            anchors.centerIn: parent
                            visible: !!tile.info?.unavailable
                            text: "No preview"
                            color: desk.p.fg
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -14
                            radius: 27
                            color: "transparent"
                            border.width: 14
                            border.color: tile.color
                        }
                        NotchIcon {
                            paletteData: desk.p
                            x: 139
                            y: 6
                            width: 36
                            height: 36
                            symbol: "circle-check"
                            color: "#fff"
                            visible: tile.info?.path === desk.stats.path
                        }
                    }
                    Row {
                        y: 156
                        spacing: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        Repeater {
                            model: tile.info?.swatches || []
                            Rectangle {
                                required property string modelData
                                width: 16
                                height: 12
                                radius: 6
                                color: modelData
                                border.color: "#34000000"
                                border.width: 1
                            }
                        }
                    }
                    NotchLabel {
                        paletteData: desk.p
                        y: 176
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.info?.name || ""
                        color: tile.active ? desk.p.bg : desk.p.fg
                        width: 176
                        horizontalAlignment: Text.AlignHCenter
                    }
                    NotchHit {
                        onPositionChanged: if (desk.galleryReveal === 1) desk.selected = tile.pos
                        onClicked: desk.applyCard(tile.pos)
                        onWheel: e => desk.step(e.angleDelta.y < 0 ? 1 : -1)
                    }
                }
            }
        }
        Carousel {
            id: filmstrip
            objectName: "filmstrip"
            visible: desk.prefs.wallGallery !== "grid"
            x: 19; y: 56; width: parent.width - 38; height: 218
            items: desk.docked && visible ? desk.matches : []
            currentPath: desk.stats.path || ""
            accent: desk.p.amber; ink: desk.p.fg; bg: desk.p.bg
            selected: desk.selected
            speed: Math.round(desk.motionTime*0.82)
            onSlide: delta => desk.step(delta)
            onChoose: index => desk.applyCard(index)
        }
        NotchLabel {
            paletteData: desk.p
            anchors.centerIn: parent
            visible: !desk.matches.length
            anchors.verticalCenterOffset: 22
            text: desk.query ? "No matches" : desk.scanning ? "Loading…" : desk.liveMode ? "No videos" : "No images"
        }
    }
}
