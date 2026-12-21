pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

Item {
    id: desk
    property var stats: ({})
    property var cards: []
    property bool activeBar: true
    property int volume: stats.volume ?? -1
    property bool muted: !!stats.muted
    property var prefs: ({})
    signal settingsRequested
    signal drawerRequested
    readonly property int motionTime: Motion.duration(prefs, 360, 340)
    readonly property int notchTime: Motion.duration(prefs, 420, 355)
    readonly property int sideTime: Motion.duration(prefs, prefs.edgeSpeed ?? 280, 290)
    readonly property int trayTime: Motion.duration(prefs, prefs.drawerSpeed ?? 320, 300)
    readonly property int wallTime: Motion.duration(prefs, prefs.wallMotion ?? 780, 720)
    readonly property string panelEffect: prefs.panelEffect || "glide"
    readonly property string pageEffect: prefs.pageEffect || "glide"
    property real pageProgress: 1
    property int pageDirection: 1
    readonly property real pageX: pageEffect === "glide" ? pageDirection * 22 * (1 - pageProgress) : 0
    readonly property real pageY: pageEffect === "rise" ? 13 * (1 - pageProgress) : 0
    readonly property real pageScale: pageEffect === "zoom" ? 0.956 + 0.044 * pageProgress : 1
    NumberAnimation {
        id: pageArrival
        target: desk; property: "pageProgress"
        from: 0; to: 1
        duration: Math.round(desk.motionTime * 0.84)
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
    }
    onMotionTimeChanged: {
        if (motionTime === 0) {
            pageArrival.stop();
            pageProgress = 1;
            revealAnimation.stop();
            reveal = notched ? 1 : 0;
        }
    }
    readonly property bool recording: (stats.recording || 0) > 0
    property bool awake: false
    readonly property color workspaceTint: prefs.spaceTint && prefs.spaceTint !== "auto" ? prefs.spaceTint : p.amber
    function readableInk(bg) {
        function linear(x) { return x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4); }
        const lum = 0.2126 * linear(bg.r) + 0.7152 * linear(bg.g) + 0.0722 * linear(bg.b);
        return lum > 0.179 ? "#000000" : "#ffffff";
    }
    readonly property bool voice: (stats.voice || 0) > 0
    readonly property bool capturing: recording || voice
    readonly property string micElapsed: voice ? stamp(Math.max(0, (now.getTime() - stats.voice) / 1000)) : ""
    readonly property string elapsed: recording ? stamp(Math.max(0, (now.getTime() - stats.recording) / 1000)) : ""
    readonly property string trackLabel: prefs.track === false || capturing ? "" : song
    readonly property int clockExtra: (prefs.seconds ? 24 : 0) + (prefs.hour12 ? 28 : 0)
    readonly property var p: prefs.accent && prefs.accent !== "auto" ? Object.assign({}, baseColors, {
        amber: prefs.accent
    }) : baseColors
    readonly property var baseColors: stats.theme || ({
            bg: "#191615",
            panel: "#312823",
            fg: "#ffedd5",
            soft: "#edcfaf",
            line: "#514039",
            dim: "#ae9380",
            amber: "#ffb460",
            ember: "#ff895c",
            peach: "#ffd79b",
            green: "#bdd296",
            coral: "#ff7862",
            muted: "#786053"
        })
    property var now: new Date()
    property int current: 1
    property var busy: []
    property string layoutName: "Grid"
    property string song: ""
    property string artist: ""
    property string cover: ""
    property bool playing: false
    property real position: 0
    property real duration: 0
    property var bridge: null
    property Item dockHost: null
    readonly property real hitBottom: notch.height
    readonly property real contentHeight: shownPage === 1 ? 334 : 368
    property var levels: []
    readonly property bool wantsSpectrum: activeBar && playing && !capturing && prefs.pulse !== false
    readonly property bool listening: wantsSpectrum && !osd && !notched && reveal < 0.39
    readonly property bool showSpectrum: listening && Math.max(...envelope) > 0.016
    property var envelope: [0,0,0,0,0]
    property var peaks: [0,0,0,0,0]
    property double sampled: 0
    onListeningChanged: {
        if (listening) sampleLevels();
        else {
            sampled = 0;
            envelope = [0,0,0,0,0];
        }
    }
    onLevelsChanged: if (listening) sampleLevels()
    function sampleLevels() {
        if (levels.length !== 32) { sampled = 0; return; }
        const bands = [0,5,11,18,25,32], next = [];
        for (let i = 0; i < 5; ++i) {
            let energy = 0, peak = 0;
            for (let j = bands[i]; j < bands[i+1]; ++j) {
                const v = levels[j];
                energy += v*v;
                peak = Math.max(peak,v);
            }
            const rms = Math.sqrt(energy/(bands[i+1]-bands[i]));
            const power = 0.68*rms + 0.32*peak;
            next.push(1.65*power/(0.65+power));
        }
        peaks = next;
        sampled = Math.max(...next) > 0 ? Date.now() : 0;
    }
    FrameAnimation {
        running: desk.listening && (desk.sampled > 0 || desk.showSpectrum)
        onTriggered: {
            const age = Date.now() - desk.sampled;
            const fresh = age >= 0 && age < 135;
            if (!fresh && desk.sampled) desk.sampled = 0;
            const dt = Math.min(0.055,Math.max(0.001,frameTime));
            const attack = 1-Math.exp(-dt/0.031);
            const release = 1-Math.exp(-dt/0.135);
            const next = [];
            for (let i = 0; i < 5; ++i) {
                const x = desk.envelope[i], target = fresh ? desk.peaks[i] : 0;
                const v = x+(target-x)*(target > x ? attack : release);
                next.push(v < 0.003 ? 0 : v);
            }
            desk.envelope = next;
        }
    }
    property bool liveMode: false
    property bool scanning: false
    readonly property var tabs: [0,1,6]
    readonly property int firstPage: tabs.includes(prefs.first) ? prefs.first : 0
    property int page: -1
    property string osd: ""
    property real osdLevel: 0
    property bool audioReady: false
    property real outputLevel: muted ? 0 : Math.max(0,volume)
    property bool showingVolume: false
    property real volumeReveal: showingVolume ? 1 : 0
    Behavior on outputLevel {
        enabled: desk.audioReady && desk.motionTime > 0
        SmoothedAnimation { velocity: -1; duration: 96; reversingMode: SmoothedAnimation.Immediate }
    }
    Behavior on volumeReveal {
        NumberAnimation {
            duration: Math.min(180, desk.motionTime)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.curve
        }
    }
    Timer {
        id: volumeTimer
        onTriggered: desk.showingVolume = false
        interval: desk.prefs.feedback || 1350
    }
    Timer {
        interval: 360; running: true
        onTriggered: desk.audioReady = true
    }
    function showVolume() {
        if (!activeBar || volume < 0 || prefs.feedback === 0) return;
        showingVolume = true;
        volumeTimer.restart();
    }
    onVolumeChanged: if (audioReady) showVolume()
    onMutedChanged: if (audioReady) showVolume()
    onActiveBarChanged: if (!activeBar) { showingVolume = false; volumeTimer.stop(); }
    property string query: ""
    property int selected: 0
    readonly property bool expanded: page >= 0
    property real reveal: 0
    readonly property bool inMotion: revealAnimation.running || dockAnimation.running || pageArrival.running
    property int shownPage: 0
    readonly property bool notched: expanded && page !== 2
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
            duration: Math.min(265,desk.motionTime)
            easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
        }
    }
    onPageChanged: {
        if (page >= 0 && page !== 2) {
            pageDirection = tabs.indexOf(page) < tabs.indexOf(shownPage) ? -1 : 1;
            const switching = page !== shownPage && reveal > 0.1;
            shownPage = page;
            pageArrival.stop();
            if (switching && motionTime && pageEffect !== "off") pageArrival.start();
            else pageProgress = 1;
        }
    }
    onNotchedChanged: {
        revealAnimation.stop();
        const goal = notched ? 1 : 0;
        const distance = Math.abs(goal - reveal);
        if (motionTime === 0 || distance < 0.01) {
            reveal = goal;
            return;
        }
        revealAnimation.from = reveal;
        revealAnimation.to = goal;
        revealAnimation.duration = Math.round(notchTime * (goal ? 1 : 0.8) * Math.sqrt(distance));
        revealAnimation.start();
    }
    NumberAnimation {
        id: revealAnimation
        objectName: "revealAnimation"
        target: desk
        property: "reveal"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.curve
    }
    readonly property bool opening: notched || reveal > 0 || docked
    readonly property var matches: cards.filter(x => !!x.live === liveMode && (!query || x.name.toLowerCase().includes(query.toLowerCase())))
    readonly property real full: Math.min(620, Math.max(1, width - 374))
    readonly property real room: (width - full) / 2 - 38
    readonly property bool compact: width < 1270
    readonly property bool narrow: width < 1000
    readonly property string clockText: Qt.locale("en_US").toString(now, (prefs.hour12 ? "h:mm" : "HH:mm") + (prefs.seconds ? ":ss" : "") + (prefs.hour12 ? " AP" : ""))
    readonly property string dateText: Qt.locale("en_US").toString(now, "dddd, MMMM d")
    readonly property string vol: muted ? "Muted" : percent(volume < 0 ? -1 : Math.round(outputLevel))
    readonly property string netIcon: stats.link === "wifi" ? "wifi" : stats.link === "lan" ? "ethernet-port" : "wifi-off"
    readonly property string bat: stats.pct >= 0 ? stats.pct + "%" : (stats.status || "BAT ?")
    readonly property string batIcon: stats.status === "Charging" ? "battery-charging" : stats.pct >= 85 ? "battery-full" : stats.pct >= 58 ? "battery-medium" : stats.pct >= 31 ? "battery-low" : stats.pct >= 0 ? "battery" : "plug"
    readonly property string audioIcon: muted ? "volume-x" : "volume-2"
    signal invoke(string name, string arg)
    signal workspace(int number)
    signal media(string action, real value)
    signal scan(bool resume)
    function mix(closed, opened) {
        return closed + (opened - closed) * headerReveal;
    }
    function fade(value, low, high) {
        const t = Math.max(0, Math.min(1, (value - low) / (high - low)));
        return t * t * (3 - 2 * t);
    }
    function percent(x) {
        return x >= 0 ? x + "%" : "—";
    }
    function stamp(s) {
        return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0");
    }
    function open(tab) {
        if (tab === 3) tab = 0;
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
        } else if (tab >= 0)
            forceActiveFocus();
    }
    function toggle(tab) {
        if (tab === 5)
            open(expanded ? -1 : firstPage);
        else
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
        osdLevel = t.startsWith("Brightness") ? stats.light : 0;
        reset.restart();
    }
    function step(k) {
        if (!matches.length) return;
        const from = filmstrip.cursor;
        selected = (selected + k + matches.length) % matches.length;
        if (filmstrip.visible) filmstrip.moveFrom(from);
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
        if (!expanded)
            return;
        if (event.key === Qt.Key_Escape)
            open(-1);
        else if (page === 2 && event.key === Qt.Key_Tab)
            switchLibrary(!liveMode);
        else if (event.key === Qt.Key_Tab)
            open(tabs[(tabs.indexOf(page) + 1) % tabs.length]);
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
        } else if (event.key === Qt.Key_Right)
            open(tabs[(tabs.indexOf(page) + 1) % tabs.length]);
        else if (event.key === Qt.Key_Left)
            open(tabs[(tabs.indexOf(page) + tabs.length - 1) % tabs.length]);
        else if (event.key === Qt.Key_Space)
            media("play", 0);
        event.accepted = true;
    }

    MouseArea {
        anchors.fill: parent
        visible: desk.notched
        onClicked: desk.open(-1)
    }
    NotchCapsule {
        paletteData: desk.p
        options: desk.prefs
        id: west
        objectName: "workspaces"
        x: 11
        readonly property real details: desk.compact ? 0 : 1 - desk.headerReveal
        readonly property real chip: desk.mix(desk.width < 740 ? 0 : 1, desk.room < 162 ? 0 : 1)
        readonly property real nameSize: desk.prefs.username === false ? 0 : (userName.width + 8) * details
        readonly property real gap: desk.mix(17, desk.room < 175 ? 5 : 17)
        readonly property real focusWidth: desk.mix(29, desk.room < 225 ? 24 : 29)
        readonly property real closedPitch: desk.compact ? Math.max(9, Math.min(17, ((desk.width - notch.closedWidth) / 2 - 123) / 8)) : 20
        readonly property real pitch: desk.mix(closedPitch, Math.max(9, Math.min(17, (desk.room - 17 - (desk.room < 162 ? 24 : desk.room < 225 ? 64 : 69)) / 8)))
        width: layoutChip.x + layoutChip.width + 9
        NotchLabel {
            paletteData: desk.p
            id: userName
            height: 36
            x: 15
            text: desk.stats.user || "Ambar"
            width: Math.min(implicitWidth, 78)
            opacity: desk.prefs.username === false ? 0 : desk.fade(west.details, 0.73, 1)
            visible: opacity > 0
            enabled: opacity > 0.8
            NotchHit {
                onClicked: desk.launch("actions")
            }
        }
        Rectangle {
            x: 15 + west.nameSize
            width: 1
            height: 14
            color: desk.p.line
            opacity: desk.prefs.username === false ? 0 : desk.fade(west.details, 0.73, 1)
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            id: spaces
            opacity: layoutChip.reverse ? 1 - desk.fade(layoutChip.progress, 0, 0.35) : 1
            enabled: opacity > 0.8
            x: 8 + west.nameSize + (desk.prefs.username === false ? 0 : west.details * west.gap)
            height: 36
            Repeater {
                model: 9
                Item {
                    id: space
                    objectName: "space" + (index+1)
                    required property int index
                    readonly property bool active: desk.current === index + 1
                    property real highlight: active ? 1 : 0
                    width: west.pitch + (west.focusWidth - west.pitch) * highlight
                    height: 36
                    Behavior on highlight {
                        NumberAnimation {
                            duration: Math.min(125,desk.motionTime)
                            easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        readonly property real dotSize: dot.containsMouse ? Math.min(10, west.pitch - 1) : 6
                        height: dotSize + (22 - dotSize) * space.highlight
                        width: dotSize + (west.focusWidth - 3 - dotSize) * space.highlight
                        radius: 12
                        color: space.active ? desk.workspaceTint : dot.containsMouse || desk.busy.indexOf(space.index + 1) !== -1 ? desk.p.peach : desk.p.muted
                        NotchLabel {
                            paletteData: desk.p
                            anchors.centerIn: parent
                            color: desk.prefs.spaceTint && desk.prefs.spaceTint !== "auto" ? desk.readableInk(desk.workspaceTint) : desk.p.bg
                            opacity: desk.fade(space.highlight, 0.44, 1)
                            visible: opacity > 0
                            text: space.index + 1
                            font.pixelSize: 12
                            font.bold: true
                        }
                    }
                    NotchHit {
                        id: dot
                        onClicked: desk.workspace(space.index + 1)
                        onWheel: ev => desk.workspace((desk.current + (ev.angleDelta.y < 0 ? 9 : 7)) % 9 + 1)
                    }
                }
            }
        }
        LayoutPicker {
            id: layoutChip
            paletteData: desk.p
            current: desk.layoutName
            details: west.details
            speed: desk.motionTime
            restingWidth: 32 * west.chip + 67 * west.details
            readonly property real restingX: spaces.x + west.pitch * 8 + west.focusWidth + 8 * west.chip
            spaceBefore: restingX - spaces.x
            spaceAfter: Math.floor(notch.x - west.x - restingX - restingWidth - 36)
            x: restingX - offset
            opacity: desk.fade(west.chip, 0.5, 1)
            enabled: opacity > 0.8
            available: desk.activeBar && !desk.docked && (!desk.opening || desk.reveal === 1) && desk.current > 0
            onChoose: name => desk.invoke("layout", name)
        }
    }
    NotchCapsule {
        paletteData: desk.p
        options: desk.prefs
        id: east
        objectName: "indicators"
        anchors.right: parent.right
        anchors.rightMargin: 11
        readonly property real details: desk.compact || desk.prefs.ram === false ? 0 : 1 - desk.headerReveal
        readonly property real labeledWidth: ipText.width + batteryText.width + 191
        readonly property bool fitsAddress: desk.room >= labeledWidth - 28
        readonly property real tight: desk.headerReveal * Math.max(0, Math.min(1, ((fitsAddress ? labeledWidth : batteryText.width + 183) - desk.room) / 28))
        readonly property real margin: 12 - tight * 3
        readonly property real gap: 11 + details * 5 - tight * 5
        readonly property real batteryLabel: desk.prefs.battery === false ? 0 : desk.mix(1, desk.room < batteryText.width + 155 ? 0 : 1)
        readonly property real networkLabel: desk.prefs.address === false ? 0 : desk.mix(desk.narrow ? 0 : 1, fitsAddress ? 1 : 0)
        width: bellChip.x + bellChip.width + 5
        Item {
            id: network
            x: east.margin
            width: 18 + (8 + ipText.width) * east.networkLabel
            height: 36
            NotchIcon {
                paletteData: desk.p
                width: 18
                height: 36
                symbol: desk.netIcon
                font.pixelSize: 16
            }
            NotchLabel {
                paletteData: desk.p
                id: ipText
                x: 26
                height: 36
                width: Math.min(140, implicitWidth)
                text: desk.stats.ip || "No IPv4"
                font.pixelSize: 12
                opacity: desk.fade(east.networkLabel, 0.86, 1)
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => desk.launch(e.button === Qt.RightButton ? "privacy" : "network")
            }
        }
        Item {
            id: memory
            x: network.x + network.width + east.gap
            width: (25 + ramText.width + 16) * east.details
            height: 36
            opacity: desk.fade(east.details, 0.8, 1)
            enabled: opacity > 0.8
            NotchIcon {
                paletteData: desk.p
                width: 18
                height: 36
                symbol: "memory-stick"
                color: desk.p.ember
            }
            NotchLabel {
                paletteData: desk.p
                id: ramText
                width: 49
                x: 25
                height: 36
                text: desk.stats.ram || "—"
                font.pixelSize: 12
            }
            NotchHit {
                anchors.rightMargin: east.gap
                onClicked: desk.launch("monitor")
            }
        }
        NotchIcon {
            paletteData: desk.p
            id: audio
            x: memory.x + memory.width
            height: 36
            width: 18
            symbol: desk.audioIcon
            NotchHit {
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: e => {
                    if (e.button === Qt.RightButton) desk.launch("audio-output");
                    else if (e.button === Qt.MiddleButton) desk.launch("audio-input");
                    else desk.invoke("mute", "");
                }
                onWheel: e => desk.invoke(e.angleDelta.y > 0 ? "up" : "down", "")
            }
        }
        Item {
            id: battery
            objectName: "batteryIndicator"
            Accessible.role: Accessible.StaticText
            Accessible.name: desk.bat
            x: audio.x + audio.width + east.gap
            width: 18 + (8 + batteryText.width) * east.batteryLabel
            height: 36
            NotchIcon {
                paletteData: desk.p
                height: 36
                width: 18
                symbol: desk.batIcon
                color: desk.stats.pct >= 0 && desk.stats.pct < 18 ? desk.p.coral : desk.p.green
            }
            NotchLabel {
                paletteData: desk.p
                id: batteryText
                x: 26
                width: Math.min(42, implicitWidth)
                height: 36
                text: desk.bat
                font.pixelSize: 12
                opacity: desk.fade(east.batteryLabel, 0.78, 1)
            }
        }
        Rectangle {
            id: bellChip
            objectName: "bellButton"
            x: battery.x + battery.width + east.gap
            height: 26
            width: 38 - 9 * east.tight
            radius: 15
            anchors.verticalCenter: parent.verticalCenter
            color: desk.p.amber
            NotchIcon {
                paletteData: desk.p
                anchors.centerIn: parent
                width: 18; height: 18
                symbol: desk.stats.quiet ? "bell-off" : "bell"
                color: desk.p.bg
            }
            NotchHit {
                onClicked: desk.toggle(4)
            }
        }
    }

    Rectangle {
        id: volumeTray
        objectName: "volumeTray"
        visible: desk.volumeReveal > 0
        anchors.horizontalCenter: notch.horizontalCenter
        width: Math.max(130, Math.min(206,notch.width-18)) * (0.90 + desk.volumeReveal*0.10)
        y: notch.height - 24
        height: 24 + 34*desk.volumeReveal
        bottomLeftRadius: 17
        bottomRightRadius: 17
        color: desk.p.bg
        clip: true
        Item {
            width: parent.width; height: 34
            anchors.bottom: parent.bottom
            opacity: desk.fade(desk.volumeReveal,0.18,0.94)
            NotchIcon {
                paletteData: desk.p; symbol: desk.audioIcon
                x: 12; width: 18; height: 28; font.pixelSize: 15
            }
            Rectangle {
                x: 36; y: 11; height: 6; radius: 3
                width: parent.width-90
                color: desk.p.line
                Rectangle {
                    objectName: "volumeFill"
                    height: 6; radius: 3; color: desk.p.amber
                    width: parent.width * Math.min(1, desk.outputLevel/100)
                }
            }
            NotchLabel {
                paletteData: desk.p
                anchors.right: parent.right; anchors.rightMargin: 12
                height: 28; font.pixelSize: 11
                text: desk.vol
            }
        }
    }
    Item {
        id: notch
        x: (desk.width - width) / 2
        objectName: "notch"
        property real closedWidth: desk.clockExtra + (desk.capturing ? 262 : desk.osd ? 264 : desk.trackLabel ? (desk.narrow ? 216 : desk.compact ? 238 : 294) : 166)
        property real pageHeight: desk.contentHeight
        readonly property string effect: desk.prefs.notchEffect || "drop"
        readonly property real arc: desk.reveal * (1-desk.reveal)
        readonly property real spread: desk.reveal + arc*(effect === "fold" ? 0.40 : effect === "bloom" ? 0.23 : 0)
        readonly property real depth: desk.reveal - arc*(effect === "fold" ? 0.24 : effect === "float" ? 0.12 : 0)
        width: closedWidth + (desk.full-closedWidth)*spread
        height: 40 + (pageHeight * desk.full / 644 - 40)*depth
        Behavior on closedWidth {
            NumberAnimation {
                duration: Math.min(desk.notchTime,185)
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
            }
        }
        Behavior on pageHeight {
            enabled: desk.notched && desk.headerReveal > 0.01 && desk.motionTime > 0
            NumberAnimation {
                duration: Math.round(desk.motionTime*0.72)
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve
            }
        }
        Rectangle {
            anchors.fill: parent
            bottomLeftRadius: 24
            bottomRightRadius: 24
            color: desk.p.bg
        }
        Repeater {
            model: 2
            Canvas {
                id: corner
                required property int index
                property color tint: desk.p.bg
                onTintChanged: requestPaint()
                x: index === 0 ? -19 : notch.width
                width: 19
                height: 19
                transform: Scale {
                    origin.x: 9.5
                    xScale: corner.index === 0 ? 1 : -1
                }
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.fillStyle = tint;
                    c.beginPath();
                    c.moveTo(0, 0);
                    c.lineTo(19, 0);
                    c.lineTo(19, 19);
                    c.bezierCurveTo(19, 8, 11, 0, 0, 0);
                    c.closePath();
                    c.fill();
                }
            }
        }
        Item {
            x: (notch.width - width) / 2
            width: notch.closedWidth
            height: 40
            opacity: 1 - desk.fade(desk.headerReveal, 0.02, 0.39)
            visible: opacity > 0
            enabled: !desk.expanded
            Row {
                anchors.centerIn: parent
                spacing: 14
                Row {
                    objectName: "notchSpectrum"
                    spacing: 3
                    height: 20
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            objectName: "notchLevel" + index
                            width: 3
                            height: 2.5 + desk.envelope[index] * 17.5
                            anchors.verticalCenter: parent.verticalCenter
                            radius: 1.5
                            color: index % 2 ? desk.p.ember : desk.p.amber
                        }
                    }
                    visible: desk.showSpectrum
                    anchors.verticalCenter: parent.verticalCenter
                }
                NotchIcon {
                    paletteData: desk.p
                    height: 38
                    visible: !desk.capturing && !desk.showSpectrum
                    width: 27
                    symbol: desk.osd ? "sliders-horizontal" : desk.playing && desk.trackLabel ? "music" : "clock"
                }
                NotchLabel {
                    paletteData: desk.p
                    objectName: "notchTime"
                    height: 38
                    font.pixelSize: 16
                    font.bold: true
                    text: desk.clockText
                    color: desk.prefs.clockTint && desk.prefs.clockTint !== "auto" ? desk.prefs.clockTint : desk.p.fg
                }
                NotchLabel {
                    paletteData: desk.p
                    height: 38
                    font.pixelSize: 12
                    color: desk.capturing ? "#ff8077" : desk.p.soft
                    objectName: "recordBadge"
                    font.bold: desk.capturing
                    text: desk.voice ? (desk.recording ? "REC + MIC  " : "● MIC  ") + desk.micElapsed : desk.recording ? "● REC  " + desk.elapsed : desk.osd || desk.trackLabel
                    visible: !!text
                    width: Math.min(implicitWidth, Math.max(0, notch.closedWidth - (desk.capturing ? 130 : 162) - desk.clockExtra))
                }
                NotchIcon {
                    paletteData: desk.p
                    height: 38
                    width: 16
                    symbol: "chevron-down"
                    transform: Translate {
                        y: notchTrigger.containsMouse && desk.motionTime ? 2 : 0
                        Behavior on y { NumberAnimation { duration: Math.min(135,desk.motionTime) } }
                    }
                    font.pixelSize: 16
                    color: desk.p.dim
                }
            }
            Rectangle {
                visible: desk.osd.startsWith("Brightness")
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                anchors.horizontalCenter: parent.horizontalCenter
                height: 3
                radius: 2
                color: desk.p.line
                width: parent.width - 46
                Rectangle {
                    height: 3
                    radius: 2
                    color: desk.p.amber
                    width: parent.width * Math.min(1, Math.max(0, desk.osdLevel / 100))
                    Behavior on width {
                        NumberAnimation {
                            duration: desk.motionTime ? 100 : 0
                        }
                    }
                }
            }
            NotchHit {
                id: notchTrigger
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: e => e.button === Qt.MiddleButton ? desk.media("play", 0) : desk.open(e.button === Qt.RightButton ? 2 : desk.firstPage)
                onWheel: e => desk.invoke(e.angleDelta.y > 0 ? "up" : "down", "")
            }
        }
        Item {
            anchors.fill: parent
            clip: true
            visible: desk.notched || desk.reveal > 0
            enabled: desk.notched
            MouseArea {
                anchors.fill: parent
            }
            Item {
                enabled: desk.headerReveal > 0.65
                width: 604
                scale: desk.full / 644 * (notch.effect === "spring" ? 1 - 0.08*notch.arc : 1)
                transformOrigin: Item.Top
                x: (notch.width - width) / 2
                y: (17 - (notch.effect === "drop" ? 18 : 8) * (1 - desk.headerReveal)) * scale
                opacity: desk.fade(desk.headerReveal, 0.32, 0.93)
                height: desk.contentHeight - 22
                Rectangle {
                    visible: desk.capturing
                    z: 3
                    x: 0
                    y: (46 - height) / 2
                    width: Math.min(106, stampLabel.implicitWidth + 18)
                    height: desk.voice && desk.recording ? 42 : 32
                    color: "#df180f16"
                    radius: 12
                    NotchLabel {
                        paletteData: desk.p
                        id: stampLabel
                        objectName: "captureTimer"
                        anchors.centerIn: parent
                        color: "#ffaba4"
                        font.pixelSize: desk.voice && desk.recording ? 12 : 13
                        width: parent.width - 12
                        horizontalAlignment: Text.AlignHCenter
                        text: "●  " + (desk.voice ? "MIC  " + desk.micElapsed : "")
                            + (desk.voice && desk.recording ? "\n●  " : "")
                            + (desk.recording ? "REC  " + desk.elapsed : "")
                    }
                }
                Row {
                    objectName: "notchTabs"
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: desk.capturing ? 28 : 0
                    spacing: 12
                    Repeater {
                        model: ["Overview", "Player", "Calendar"]
                        NotchButton {
                            paletteData: desk.p
                            motionTime: desk.motionTime
                            required property int index
                            required property string modelData
                            id: pageTab
                            objectName: "notchTab"+index
                            label: modelData
                            glyph: ["layout-dashboard", "music", "calendar-days"][index]
                            width: desk.capturing ? 136 : 156
                            height: 46
                            radius: 19
                            iconSize: 21
                            labelSize: 15
                            primary: desk.shownPage === desk.tabs[index]
                            transform: Translate {
                                y: desk.motionTime ? -7 * (1 - desk.fade(desk.headerReveal,0.16+pageTab.index*0.06,0.71+pageTab.index*0.06)) : 0
                            }
                            onPressed: desk.open(desk.tabs[index])
                        }
                    }
                }
                NotchButton {
                    paletteData: desk.p
                    motionTime: desk.motionTime
                    anchors.right: parent.right
                    glyph: "x"
                    y: 4
                    Accessible.name: "Close"
                    Rectangle {
                        visible: desk.capturing
                        x: parent.width - 8
                        y: 0
                        width: 8
                        height: 8
                        radius: 4
                        color: "#ff756b"
                    }
                    width: 38
                    height: 38
                    radius: 19
                    onPressed: desk.open(-1)
                }
                Item {
                    visible: desk.shownPage === 0
                    x: desk.pageX
                    opacity: desk.pageProgress
                    scale: desk.pageScale
                    y: desk.pageY + 66
                    width: parent.width
                    height: 258
                    Rectangle {
                        width: 278
                        height: 195
                        radius: 19
                        color: desk.p.panel
                    }
                    Column {
                        x: 300
                        width: parent.width - x
                        spacing: 16
                        Rectangle {
                            width: parent.width
                            height: 61
                            radius: 14
                            color: desk.p.panel
                            NotchIcon {
                                paletteData: desk.p
                                x: 14
                                height: 61
                                symbol: "music"
                            }
                            NotchLabel {
                                paletteData: desk.p
                                x: 43
                                y: 10
                                font.pixelSize: 14
                                width: parent.width - 100
                                text: desk.song || "Nothing playing"
                            }
                            NotchLabel {
                                paletteData: desk.p
                                x: 43
                                y: 33
                                width: parent.width - 100
                                color: desk.p.dim
                                font.pixelSize: 12
                                text: desk.artist || "Open the player"
                            }
                            NotchHit {
                                onClicked: desk.open(1)
                            }
                            NotchButton {
                                paletteData: desk.p
                                motionTime: desk.motionTime
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                y: 10
                                width: 41
                                height: 41
                                primary: true
                                glyph: desk.playing ? "pause" : "play"
                                onPressed: desk.media("play", 0)
                            }
                        }
                        NotchMeter {
                            paletteData: desk.p
                            width: parent.width
                            caption: "Volume"
                            icon: desk.audioIcon
                            number: desk.vol
                            value: desk.outputLevel / 100
                            onToggle: desk.invoke("mute", "")
                            onSetTo: v => desk.invoke("volume", String(Math.round(v * 100)))
                        }
                        NotchMeter {
                            paletteData: desk.p
                            width: parent.width
                            caption: "Brightness"
                            icon: "sun"
                            number: desk.percent(desk.stats.light)
                            value: (desk.stats.light || 0) / 100
                            onSetTo: v => desk.invoke("light", String(Math.max(3, Math.round(v * 100))))
                        }
                    }
                    Row {
                        y: 211
                        objectName: "overviewActions"
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8
                        Repeater {
                            model: [
                                ["square-terminal", "Terminal", "term"],
                                ["folder-open", "Projects", "project"],
                                ["notebook-pen", "Notes", "notes"],
                                ["scan-line", "Capture", "region"],
                                [desk.recording ? "square" : "circle-dot", desk.recording ? "Stop" : "Record", desk.recording ? "record-stop" : "record"],
                                [desk.voice ? "save" : "mic", desk.voice ? "Save" : "Voice", "voice"]
                            ]
                            NotchButton {
                                paletteData: desk.p
                                motionTime: desk.motionTime
                                required property int index
                                required property var modelData
                                glyph: modelData[0]
                                label: modelData[1]
                                objectName: index === 4 ? "recordButton" : index === 5 ? "voiceButton" : modelData[2] + "Button"
                                width: 68
                                height: 58
                                stacked: true
                                iconSize: 20
                                labelSize: 12
                                danger: (index === 4 && desk.recording) || (index === 5 && desk.voice)
                                onPressed: index === 5 ? desk.invoke("voice", "") : desk.launch(modelData[2])
                            }
                        }
                        NotchButton {
                            paletteData: desk.p
                            motionTime: desk.motionTime
                            objectName: "settingsButton"
                            Accessible.name: "Settings"
                            glyph: "settings"; width: 44; height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            iconSize: 21
                            onPressed: { desk.open(-1); desk.settingsRequested(); }
                        }
                        NotchButton {
                            paletteData: desk.p
                            motionTime: desk.motionTime
                            objectName: "lockButton"
                            Accessible.name: "Lock"
                            glyph: "lock-keyhole"; width: 44; height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            iconSize: 21
                            onPressed: desk.launch("lock")
                        }
                        NotchButton {
                            paletteData: desk.p
                            motionTime: desk.motionTime
                            objectName: "powerButton"
                            Accessible.name: "Power"
                            glyph: "power"; width: 44; height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            iconSize: 21
                            primary: true
                            onPressed: desk.launch("power")
                        }
                    }
                }
                Item {
                    objectName: "playerContent"
                    visible: desk.shownPage === 1
                    x: desk.pageX
                    opacity: desk.pageProgress
                    scale: desk.pageScale
                    y: desk.pageY + 68
                    width: parent.width
                    height: 230
                    Rectangle {
                        width: 230
                        height: 230
                        radius: 21
                        clip: true
                        color: desk.p.panel
                        Image {
                            id: art
                            anchors.fill: parent
                            source: desk.opening && desk.shownPage === 1 ? (desk.cover || desk.stats.wall || "") : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 360
                            asynchronous: true
                        }
                        NotchIcon {
                            paletteData: desk.p
                            anchors.centerIn: parent
                            symbol: "music"
                            font.pixelSize: 52
                            color: desk.p.fg
                            visible: !desk.cover || art.status === Image.Error
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -22
                            radius: 42
                            color: "transparent"
                            border.color: desk.p.bg
                            border.width: 22
                        }
                    }
                    Item {
                        x: 256
                        width: parent.width - x
                        height: 230
                        NotchLabel {
                            paletteData: desk.p
                            text: desk.playing ? "NOW PLAYING" : desk.song ? "PAUSED" : "MEDIA"
                            font.pixelSize: 10
                            font.letterSpacing: 2
                            color: desk.p.amber
                        }
                        NotchLabel {
                            paletteData: desk.p
                            y: 26
                            text: desk.song || "Nothing playing"
                            font.pixelSize: 26
                            font.bold: true
                            width: parent.width
                        }
                        NotchLabel {
                            paletteData: desk.p
                            y: 63
                            text: desk.artist || "Start a track in a media app."
                            font.pixelSize: 15
                            color: desk.p.dim
                            width: parent.width
                        }
                        Rectangle {
                            width: parent.width
                            y: 112
                            height: 6
                            radius: 4
                            color: desk.p.line
                            Rectangle {
                                height: 5
                                width: parent.width * Math.min(1, desk.position / Math.max(1, desk.duration))
                                color: desk.p.amber
                                radius: 4
                            }
                            NotchHit {
                                anchors.margins: -6
                                onClicked: e => desk.media("seek", Math.max(0, Math.min(1, (e.x - 6) / parent.width)) * desk.duration)
                            }
                        }
                        NotchLabel {
                            paletteData: desk.p
                            y: 125
                            text: desk.stamp(desk.position)
                            font.pixelSize: 11
                            color: desk.p.dim
                        }
                        NotchLabel {
                            paletteData: desk.p
                            y: 125
                            anchors.right: parent.right
                            text: desk.stamp(desk.duration)
                            font.pixelSize: 11
                            color: desk.p.dim
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 160
                            objectName: "transport"
                            spacing: 16
                            NotchButton {
                                paletteData: desk.p
                                motionTime: desk.motionTime
                                glyph: "skip-back"
                                anchors.verticalCenter: parent.verticalCenter
                                height: 52
                                width: 52
                                iconSize: 22
                                radius: 26
                                onPressed: desk.media("prev", 0)
                            }
                            NotchButton {
                                paletteData: desk.p
                                motionTime: desk.motionTime
                                glyph: desk.playing ? "pause" : "play"
                                height: 60
                                width: 76
                                iconSize: 26
                                radius: 30
                                primary: true
                                onPressed: desk.media("play", 0)
                            }
                            NotchButton {
                                paletteData: desk.p
                                motionTime: desk.motionTime
                                glyph: "skip-forward"
                                anchors.verticalCenter: parent.verticalCenter
                                height: 52
                                width: 52
                                iconSize: 22
                                radius: 26
                                onPressed: desk.media("next", 0)
                            }
                        }
                    }
                }
                Agenda {
                    objectName: "calendarContent"
                    effect: desk.prefs.calendarEffect || "cascade"
                    speed: desk.motionTime
                    compact: desk.shownPage === 0
                    visible: desk.shownPage === 6 || compact
                    p: desk.p; bridge: desk.bridge
                    x: desk.pageX + (compact ? 12 : 0)
                    opacity: desk.pageProgress
                    transformOrigin: Item.TopLeft
                    scale: desk.pageScale * (compact ? 0.74 : 1)
                    y: desk.pageY + (compact ? 71 : 74); width: parent.width; height: 250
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
        scale: fit * (0.88 + 0.12 * desk.galleryReveal)
        x: (parent.width-width)/2
        y: parent.height-height + 12 * fit * (1-desk.galleryReveal)
        opacity: desk.fade(desk.galleryReveal, 0.03, 0.92)
        clip: true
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
