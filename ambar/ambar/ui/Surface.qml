pragma ComponentBehavior: Bound
import QtQuick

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
    readonly property int motionTime: prefs.motion ?? 360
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
    property string layoutName: "Master"
    property string song: ""
    property string artist: ""
    property string cover: ""
    property bool playing: false
    property real position: 0
    property real duration: 0
    property int page: -1
    property string osd: ""
    property real osdLevel: 0
    property string query: ""
    property int selected: 0
    readonly property bool expanded: page >= 0
    property real reveal: 0
    readonly property bool inMotion: revealAnimation.running
    property int shownPage: 0
    onPageChanged: {
        if (page >= 0)
            shownPage = page;
    }
    onExpandedChanged: {
        revealAnimation.stop();
        const goal = expanded ? 1 : 0;
        const distance = Math.abs(goal - reveal);
        if (motionTime === 0 || distance < 0.01) {
            reveal = goal;
            return;
        }
        revealAnimation.from = reveal;
        revealAnimation.to = goal;
        revealAnimation.duration = Math.round(motionTime * Math.sqrt(distance));
        revealAnimation.start();
    }
    NumberAnimation {
        id: revealAnimation
        objectName: "revealAnimation"
        target: desk
        property: "reveal"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.26, 0.14, 0.32, 1, 1, 1]
    }
    readonly property bool opening: expanded || reveal > 0
    readonly property var matches: query ? cards.filter(x => x.name.toLowerCase().includes(query.toLowerCase())) : cards
    readonly property real full: Math.min(644, Math.max(1, width - 374))
    readonly property real room: (width - full) / 2 - 38
    readonly property bool compact: width < 1270
    readonly property bool narrow: width < 1000
    readonly property string clockText: Qt.locale("en_US").toString(now, (prefs.hour12 ? "h:mm" : "HH:mm") + (prefs.seconds ? ":ss" : "") + (prefs.hour12 ? " AP" : ""))
    readonly property string dateText: Qt.locale("en_US").toString(now, "dddd, MMMM d")
    readonly property string vol: muted ? "Muted" : percent(volume)
    readonly property string netIcon: stats.link === "wifi" ? "" : stats.link === "lan" ? "󰈀" : "󰖪"
    readonly property string bat: stats.pct >= 0 ? stats.pct + "%" : (stats.status || "BAT ?")
    readonly property string batIcon: stats.status === "Charging" ? "󰂄" : stats.pct >= 85 ? "" : stats.pct >= 58 ? "" : stats.pct >= 31 ? "" : stats.pct >= 0 ? "" : ""
    readonly property string audioIcon: muted ? "󰝟" : "󰕾"
    signal invoke(string name, string arg)
    signal workspace(int number)
    signal media(string action, real value)
    signal scan
    function mix(closed, opened) {
        return closed + (opened - closed) * reveal;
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
        if (tab === 4) {
            page = -1;
            drawerRequested();
            return;
        }
        page = tab;
        if (tab >= 0) {
            query = "";
            selected = 0;
        }
        if (tab === 2)
            scan();
        if (tab >= 0)
            forceActiveFocus();
    }
    function toggle(tab) {
        if (tab === 5)
            open(expanded ? -1 : (prefs.first ?? 0));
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
        osdLevel = t.startsWith("Brightness") ? stats.light : (muted ? 0 : volume);
        reset.restart();
    }
    function step(k) {
        if (matches.length)
            selected = (selected + k + matches.length) % matches.length;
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
    Keys.onPressed: event => {
        if (!expanded)
            return;
        if (event.key === Qt.Key_Escape)
            open(-1);
        else if (event.key === Qt.Key_Tab)
            open((page + 1) % 4);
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
            open((page + 1) % 4);
        else if (event.key === Qt.Key_Left)
            open((page + 3) % 4);
        else if (event.key === Qt.Key_Space)
            media("play", 0);
        event.accepted = true;
    }

    component T: Text {
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: desk.p.fg
        elide: Text.ElideRight
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
    }
    component I: T {
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 17
        font.weight: Font.Normal
        color: desk.p.amber
        horizontalAlignment: Text.AlignHCenter
    }
    component Hit: MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
    }
    component Capsule: Rectangle {
        y: 8
        height: 36
        color: Qt.alpha(desk.p.bg, (desk.prefs.opacity ?? 100) / 100)
        radius: desk.prefs.shape ?? 18
        border.width: 1
        border.color: Qt.alpha(desk.p.fg, 0.09)
    }
    component Logo: Canvas {
        width: 27
        height: 27
        property color sun: desk.p.amber
        property color ink: desk.p.bg
        onSunChanged: requestPaint()
        onInkChanged: requestPaint()
        onPaint: {
            let c = getContext("2d");
            c.reset();
            c.save();
            c.fillStyle = sun;
            c.beginPath();
            c.arc(13.5, 13.5, 13.2, 0, Math.PI * 2);
            c.fill();
            c.clip();
            c.fillStyle = ink;
            for (let b of [[0, 15, 5], [6, 11, 4], [11, 6, 5], [17, 13, 4], [22, 10, 5]])
                c.fillRect(b[0], b[1], b[2], 9);
            c.fillRect(0, 17, 27, 10);
            c.fillStyle = sun;
            c.fillRect(4, 19, 19, 1.5);
            c.fillRect(8, 23, 11, 1.5);
            c.restore();
        }
    }
    component B: Rectangle {
        id: bb
        property string glyph: ""
        property string label: ""
        property bool primary: false
        property bool danger: false
        signal pressed
        width: label ? 108 : 38
        height: 38
        radius: 13
        color: danger ? "#ff8077" : primary ? desk.p.amber : mouse.containsMouse ? desk.p.line : desk.p.panel
        Behavior on color {
            ColorAnimation {
                duration: desk.motionTime ? 125 : 0
            }
        }
        Row {
            anchors.centerIn: parent
            spacing: bb.label && bb.glyph ? (bb.width < 90 ? 5 : 8) : 0
            I {
                height: bb.height
                text: bb.glyph
                font.pixelSize: bb.label && bb.width < 90 ? 14 : 17
                color: bb.primary || bb.danger ? desk.p.bg : desk.p.amber
                visible: !!text
            }
            T {
                height: bb.height
                font.pixelSize: bb.label && bb.width < 90 ? 11 : 12
                text: bb.label
                color: bb.primary || bb.danger ? desk.p.bg : desk.p.fg
                visible: !!text
            }
        }
        Hit {
            id: mouse
            onClicked: bb.pressed()
        }
    }
    component Meter: Item {
        id: level
        property string icon
        property string caption
        property string number
        property real value
        signal setTo(real v)
        signal toggle
        height: 54
        I {
            text: level.icon
            width: 21
            height: 22
            Hit {
                onClicked: level.toggle()
            }
        }
        T {
            x: 30
            height: 22
            text: level.caption
        }
        T {
            anchors.right: parent.right
            height: 22
            text: level.number
            color: desk.p.soft
            font.pixelSize: 12
        }
        Rectangle {
            y: 32
            width: parent.width
            height: 7
            radius: 4
            color: desk.p.line
            Rectangle {
                width: Math.max(0, Math.min(1, level.value)) * parent.width
                height: 7
                radius: 4
                color: desk.p.amber
            }
            Hit {
                anchors.margins: -5
                onClicked: e => level.setTo(Math.max(0, Math.min(1, (e.x - 5) / parent.width)))
            }
        }
    }
    component Bars: Row {
        id: bars
        property int beat: 0
        spacing: 3
        height: 20
        Timer {
            id: musicPulse
            interval: 66
            repeat: true
            running: desk.prefs.pulse !== false && bars.visible && desk.activeBar && desk.playing && !desk.opening
            onTriggered: bars.beat = (bars.beat + 1) % 60
        }
        Repeater {
            model: 5
            Rectangle {
                required property int index
                width: 3
                height: musicPulse.running ? Math.round(11 + 6 * Math.sin(bars.beat * (8 - index) * Math.PI / 30 + index * 1.2)) : [6, 13, 18, 10, 6][index]
                anchors.verticalCenter: parent.verticalCenter
                radius: 2
                color: index % 2 ? desk.p.ember : desk.p.amber
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        visible: desk.expanded
        onClicked: desk.open(-1)
    }
    Capsule {
        id: west
        objectName: "workspaces"
        x: 11
        readonly property real details: desk.compact ? 0 : 1 - desk.reveal
        readonly property real chip: desk.mix(desk.width < 810 ? 0 : 1, desk.room < 225 ? 0 : 1)
        readonly property real nameSize: desk.prefs.username === false ? 0 : (userName.width + 8) * details
        readonly property real gap: desk.mix(17, desk.room < 175 ? 5 : 17)
        readonly property real focusWidth: desk.mix(29, desk.room < 225 ? 24 : 29)
        readonly property real pitch: desk.mix(desk.compact ? 17 : 20, Math.max(9, Math.min(17, (desk.room - 42 - (desk.room < 175 ? 5 : 17) - (desk.room < 225 ? 24 : 69)) / 8)))
        width: layoutChip.x + layoutChip.width + 9
        Logo {
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            Hit {
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: e => e.button === Qt.MiddleButton ? desk.toggle(2) : desk.launch(e.button === Qt.RightButton ? "help" : "apps")
            }
        }
        T {
            id: userName
            height: 36
            x: 41
            text: desk.stats.user || "Ambar"
            width: Math.min(implicitWidth, 78)
            opacity: desk.prefs.username === false ? 0 : desk.fade(west.details, 0.73, 1)
            visible: opacity > 0
            enabled: opacity > 0.8
            Hit {
                onClicked: desk.launch("actions")
            }
        }
        Rectangle {
            x: 41 + west.nameSize
            width: 1
            height: 14
            color: desk.p.line
            opacity: desk.fade(west.gap, 13, 17)
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            id: spaces
            x: 33 + west.nameSize + west.gap
            height: 36
            Repeater {
                model: 9
                Item {
                    id: space
                    required property int index
                    readonly property bool active: desk.current === index + 1
                    property real highlight: active ? 1 : 0
                    width: west.pitch + (west.focusWidth - west.pitch) * highlight
                    height: 36
                    Behavior on highlight {
                        NumberAnimation {
                            duration: desk.motionTime ? 150 : 0
                            easing.type: Easing.OutCubic
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        readonly property real dotSize: dot.containsMouse ? Math.min(10, west.pitch - 1) : 6
                        height: dotSize + (22 - dotSize) * space.highlight
                        width: dotSize + (west.focusWidth - 3 - dotSize) * space.highlight
                        radius: 12
                        color: space.active ? desk.workspaceTint : dot.containsMouse || desk.busy.indexOf(space.index + 1) !== -1 ? desk.p.peach : desk.p.muted
                        T {
                            anchors.centerIn: parent
                            color: desk.prefs.spaceTint && desk.prefs.spaceTint !== "auto" ? desk.readableInk(desk.workspaceTint) : desk.p.bg
                            opacity: desk.fade(space.highlight, 0.44, 1)
                            visible: opacity > 0
                            text: space.index + 1
                            font.pixelSize: 12
                            font.bold: true
                        }
                    }
                    Hit {
                        id: dot
                        onClicked: desk.workspace(space.index + 1)
                        onWheel: ev => desk.workspace((desk.current + (ev.angleDelta.y < 0 ? 9 : 7)) % 9 + 1)
                    }
                }
            }
        }
        Rectangle {
            id: layoutChip
            x: spaces.x + west.pitch * 8 + west.focusWidth + 8 * west.chip
            width: 32 * west.chip + 67 * west.details
            height: 26
            anchors.verticalCenter: parent.verticalCenter
            radius: 13
            opacity: desk.fade(west.chip, 0.5, 1)
            enabled: opacity > 0.8
            color: layoutMouse.containsMouse ? desk.p.line : desk.p.panel
            I {
                x: 7 + 8 * west.details
                height: 26
                width: 18
                text: "󰕰"
            }
            T {
                x: 39
                height: 26
                width: 57
                opacity: desk.fade(west.details, 0.79, 1)
                font.pixelSize: 12
                text: desk.layoutName
            }
            Hit {
                id: layoutMouse
                onClicked: desk.invoke("layout", "")
            }
        }
    }
    Capsule {
        id: east
        objectName: "indicators"
        anchors.right: parent.right
        anchors.rightMargin: 11
        readonly property real details: desk.compact || desk.prefs.ram === false ? 0 : 1 - desk.reveal
        readonly property real labeledWidth: ipText.width + batteryText.width + 225
        readonly property bool fitsAddress: desk.room >= labeledWidth - 28
        readonly property real tight: desk.reveal * Math.max(0, Math.min(1, ((fitsAddress ? labeledWidth : batteryText.width + 217) - desk.room) / 28))
        readonly property real margin: 12 - tight * 3
        readonly property real gap: 11 + details * 5 - tight * 5
        readonly property real batteryLabel: desk.prefs.battery === false ? 0 : desk.mix(1, desk.room < batteryText.width + 189 ? 0 : 1)
        readonly property real networkLabel: desk.prefs.address === false ? 0 : desk.mix(desk.narrow ? 0 : 1, fitsAddress ? 1 : 0)
        width: gear.x + gear.width + 5
        Item {
            id: network
            x: east.margin
            width: 18 + (8 + ipText.width) * east.networkLabel
            height: 36
            I {
                width: 18
                height: 36
                text: desk.netIcon
                font.pixelSize: 15
            }
            T {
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
            I {
                width: 18
                height: 36
                text: "󰘚"
                color: desk.p.ember
            }
            T {
                id: ramText
                width: 49
                x: 25
                height: 36
                text: desk.stats.ram || "—"
                font.pixelSize: 12
            }
            Hit {
                anchors.rightMargin: east.gap
                onClicked: desk.launch("monitor")
            }
        }
        I {
            id: audio
            x: memory.x + memory.width
            height: 36
            width: 18
            text: desk.audioIcon
            Hit {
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
            x: audio.x + audio.width + east.gap
            width: 18 + (8 + batteryText.width) * east.batteryLabel
            height: 36
            I {
                height: 36
                width: 18
                text: desk.batIcon
                color: desk.stats.pct >= 0 && desk.stats.pct < 18 ? desk.p.coral : desk.p.green
            }
            T {
                id: batteryText
                x: 26
                width: Math.min(42, implicitWidth)
                height: 36
                text: desk.bat
                font.pixelSize: 12
                opacity: desk.fade(east.batteryLabel, 0.78, 1)
            }
            Hit {
                onClicked: desk.toggle(3)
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
            I {
                anchors.centerIn: parent
                text: desk.stats.quiet ? "󰂛" : "󰂚"
                color: desk.p.bg
            }
            Hit {
                onClicked: desk.toggle(4)
            }
        }
        Rectangle {
            id: gear
            objectName: "settingsButton"
            x: bellChip.x + bellChip.width + 4
            anchors.verticalCenter: parent.verticalCenter
            width: 30 - 4 * east.tight
            height: 26
            radius: 13
            color: gearHit.containsMouse ? desk.p.line : desk.p.panel
            I {
                anchors.centerIn: parent
                text: "󰒓"
                rotation: gearHit.containsMouse ? 45 : 0
                Behavior on rotation {
                    NumberAnimation {
                        duration: desk.motionTime ? 170 : 0
                    }
                }
            }
            Hit {
                id: gearHit
                onClicked: {
                    desk.open(-1);
                    desk.settingsRequested();
                }
            }
        }
    }

    Item {
        id: notch
        x: (desk.width - width) / 2
        objectName: "notch"
        property real closedWidth: desk.clockExtra + (desk.capturing ? 262 : desk.osd ? 264 : desk.trackLabel ? (desk.narrow ? 216 : desk.compact ? 238 : 294) : 166)
        property real pageHeight: desk.shownPage === 2 ? 375 : desk.shownPage === 1 ? 319 : 346
        width: desk.mix(closedWidth, desk.full)
        height: desk.mix(40, pageHeight * desk.full / 644)
        Behavior on closedWidth {
            NumberAnimation {
                duration: desk.motionTime ? 210 : 0
                easing.type: Easing.OutCubic
            }
        }
        Behavior on pageHeight {
            enabled: desk.expanded && desk.reveal > 0.01
            NumberAnimation {
                duration: desk.motionTime ? 240 : 0
                easing.type: Easing.InOutCubic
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
            opacity: 1 - desk.fade(desk.reveal, 0.02, 0.32)
            visible: opacity > 0
            enabled: !desk.expanded
            Row {
                anchors.centerIn: parent
                spacing: 11
                Bars {
                    visible: !desk.osd && !!desk.trackLabel
                    anchors.verticalCenter: parent.verticalCenter
                }
                I {
                    height: 38
                    visible: !desk.capturing && (!desk.trackLabel || !!desk.osd)
                    text: desk.osd ? "󰒓" : "󰥔"
                }
                T {
                    objectName: "notchTime"
                    height: 38
                    font.pixelSize: 16
                    font.bold: true
                    text: desk.clockText
                    color: desk.prefs.clockTint && desk.prefs.clockTint !== "auto" ? desk.prefs.clockTint : desk.p.fg
                }
                T {
                    height: 38
                    font.pixelSize: 12
                    color: desk.capturing ? "#ff8077" : desk.p.soft
                    objectName: "recordBadge"
                    font.bold: desk.capturing
                    text: desk.voice ? (desk.recording ? "REC + MIC  " : "● MIC  ") + desk.micElapsed : desk.recording ? "● REC  " + desk.elapsed : desk.osd || desk.trackLabel
                    visible: !!text
                    width: Math.min(implicitWidth, Math.max(0, notch.closedWidth - (desk.capturing ? 120 : 152) - desk.clockExtra))
                }
                I {
                    height: 38
                    text: ""
                    font.pixelSize: 13
                    color: desk.p.dim
                }
            }
            Rectangle {
                visible: desk.osd !== ""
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
            Hit {
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: e => e.button === Qt.MiddleButton ? desk.media("play", 0) : desk.open(e.button === Qt.RightButton ? 2 : (desk.prefs.first ?? 0))
                onWheel: e => desk.invoke(e.angleDelta.y > 0 ? "up" : "down", "")
            }
        }
        Item {
            anchors.fill: parent
            clip: true
            visible: desk.opening
            enabled: desk.expanded
            MouseArea {
                anchors.fill: parent
            }
            Item {
                enabled: desk.reveal > 0.65
                width: 604
                scale: desk.full / 644
                transformOrigin: Item.Top
                x: (notch.width - width) / 2
                y: Math.round((14 - 12 * (1 - desk.reveal)) * scale)
                opacity: desk.fade(desk.reveal, 0.22, 0.88)
                height: 322
                Row {
                    spacing: 6
                    Repeater {
                        model: ["Overview", "Player", "Wallpapers", "System", "Inbox"]
                        B {
                            required property int index
                            required property string modelData
                            label: modelData
                            glyph: ["󰕮", "", "", "󰍛", "󰂚"][index]
                            width: [116, 94, 133, 100, 90][index]
                            height: 34
                            radius: 16
                            primary: desk.shownPage === index
                            onPressed: desk.open(index)
                        }
                    }
                }
                B {
                    anchors.right: parent.right
                    glyph: ""
                    Rectangle {
                        visible: desk.capturing
                        x: parent.width - 8
                        y: 0
                        width: 8
                        height: 8
                        radius: 4
                        color: "#ff756b"
                    }
                    width: 34
                    height: 34
                    radius: 17
                    onPressed: desk.open(-1)
                }
                Item {
                    visible: desk.shownPage === 0
                    y: 51
                    width: parent.width
                    height: 258
                    Rectangle {
                        width: 270
                        height: 186
                        radius: 17
                        color: desk.p.panel
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: desk.stats.wall || ""
                            visible: parent.parent.visible
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 320
                            asynchronous: true
                        }
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop {
                                    position: 0
                                    color: "#270e0c11"
                                }
                                GradientStop {
                                    position: 1
                                    color: "#bd0e0c11"
                                }
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -17
                            radius: 34
                            color: "transparent"
                            border.color: desk.p.bg
                            border.width: 17
                            antialiasing: true
                        }
                        Rectangle {
                            visible: desk.capturing
                            x: 18
                            y: 16
                            width: stampLabel.implicitWidth + 22
                            height: 25
                            color: "#df180f16"
                            radius: 12
                            T {
                                id: stampLabel
                                objectName: "captureTimer"
                                anchors.centerIn: parent
                                color: "#ffaba4"
                                font.pixelSize: 12
                                text: "●  " + (desk.voice ? "MIC  " + desk.micElapsed : "")
                                    + (desk.voice && desk.recording ? "    " : "")
                                    + (desk.recording ? "REC  " + desk.elapsed : "")
                            }
                        }
                        T {
                            x: 18
                            y: 52
                            font.pixelSize: desk.clockExtra > 30 ? 33 : desk.clockExtra ? 43 : 54
                            font.letterSpacing: -2
                            text: desk.clockText
                            color: "#fff7ee"
                            font.bold: true
                        }
                        T {
                            x: 21
                            y: 118
                            text: desk.dateText
                            font.pixelSize: 15
                            color: "#fff7ee"
                        }
                        Row {
                            x: 22
                            y: 151
                            spacing: 5
                            Repeater {
                                model: [desk.p.amber, desk.p.ember, desk.p.peach, desk.p.green, desk.p.fg]
                                Rectangle {
                                    required property string modelData
                                    width: 10
                                    height: 10
                                    radius: 6
                                    color: modelData
                                }
                            }
                        }
                        Hit {
                            onClicked: desk.open(2)
                        }
                    }
                    Column {
                        x: 292
                        width: parent.width - x
                        spacing: 10
                        Rectangle {
                            width: parent.width
                            height: 57
                            radius: 14
                            color: desk.p.panel
                            I {
                                x: 14
                                height: 57
                                text: ""
                            }
                            T {
                                x: 43
                                y: 10
                                width: parent.width - 100
                                text: desk.song || "Nothing playing"
                            }
                            T {
                                x: 43
                                y: 30
                                width: parent.width - 100
                                color: desk.p.dim
                                font.pixelSize: 12
                                text: desk.artist || "Open the player"
                            }
                            Hit {
                                onClicked: desk.open(1)
                            }
                            B {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                y: 10
                                width: 37
                                height: 37
                                primary: true
                                glyph: desk.playing ? "" : ""
                                onPressed: desk.media("play", 0)
                            }
                        }
                        Meter {
                            width: parent.width
                            caption: "Volume"
                            icon: desk.audioIcon
                            number: desk.vol
                            value: desk.muted ? 0 : (desk.volume || 0) / 100
                            onToggle: desk.invoke("mute", "")
                            onSetTo: v => desk.invoke("volume", String(Math.round(v * 100)))
                        }
                        Meter {
                            width: parent.width
                            caption: "Brightness"
                            icon: "󰃠"
                            number: desk.percent(desk.stats.light)
                            value: (desk.stats.light || 0) / 100
                            onSetTo: v => desk.invoke("light", String(Math.max(3, Math.round(v * 100))))
                        }
                    }
                    Row {
                        y: 204
                        spacing: 8
                        Repeater {
                            model: [["", "Terminal", "term"], ["󰉋", "Projects", "project"], ["󰎞", "Notes", "notes"], ["󰹑", "Capture", "region"], [desk.recording ? "" : "", desk.recording ? "Stop" : "Record", desk.recording ? "record-stop" : "record"], [desk.voice ? "" : "", desk.voice ? "Save" : "Voice", "voice"], ["", "", "lock"], ["", "", "power"]]
                            B {
                                required property int index
                                required property var modelData
                                glyph: modelData[0]
                                label: modelData[1]
                                objectName: index === 4 ? "recordButton" : index === 5 ? "voiceButton" : ""
                                width: [86, 84, 68, 82, 77, 73, 39, 39][index]
                                height: 46
                                primary: index === 7
                                danger: (index === 4 && desk.recording) || (index === 5 && desk.voice)
                                onPressed: index === 5 ? desk.invoke("voice", "") : desk.launch(modelData[2])
                            }
                        }
                    }
                }
                Item {
                    visible: desk.shownPage === 1
                    y: 56
                    width: parent.width
                    height: 224
                    Rectangle {
                        width: 219
                        height: 219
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
                        I {
                            anchors.centerIn: parent
                            text: ""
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
                        x: 245
                        width: parent.width - x
                        height: 219
                        T {
                            text: desk.playing ? "NOW PLAYING" : desk.song ? "PAUSED" : "MEDIA"
                            font.pixelSize: 10
                            font.letterSpacing: 2
                            color: desk.p.amber
                        }
                        T {
                            y: 26
                            text: desk.song || "Nothing playing"
                            font.pixelSize: 25
                            font.bold: true
                            width: parent.width
                        }
                        T {
                            y: 63
                            text: desk.artist || "Start a track in a media app."
                            font.pixelSize: 15
                            color: desk.p.dim
                            width: parent.width
                        }
                        Rectangle {
                            width: parent.width
                            y: 106
                            height: 5
                            radius: 4
                            color: desk.p.line
                            Rectangle {
                                height: 5
                                width: parent.width * Math.min(1, desk.position / Math.max(1, desk.duration))
                                color: desk.p.amber
                                radius: 4
                            }
                            Hit {
                                anchors.margins: -6
                                onClicked: e => desk.media("seek", Math.max(0, Math.min(1, (e.x - 6) / parent.width)) * desk.duration)
                            }
                        }
                        T {
                            y: 119
                            text: desk.stamp(desk.position)
                            font.pixelSize: 11
                            color: desk.p.dim
                        }
                        T {
                            y: 119
                            anchors.right: parent.right
                            text: desk.stamp(desk.duration)
                            font.pixelSize: 11
                            color: desk.p.dim
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 153
                            spacing: 16
                            B {
                                glyph: ""
                                height: 49
                                width: 49
                                radius: 26
                                onPressed: desk.media("prev", 0)
                            }
                            B {
                                glyph: desk.playing ? "" : ""
                                height: 54
                                width: 67
                                radius: 28
                                primary: true
                                onPressed: desk.media("play", 0)
                            }
                            B {
                                glyph: ""
                                height: 49
                                width: 49
                                radius: 26
                                onPressed: desk.media("next", 0)
                            }
                        }
                    }
                }
                Item {
                    visible: desk.shownPage === 2
                    y: 51
                    width: parent.width
                    height: 290
                    T {
                        y: 2
                        text: desk.query ? "Search    " + desk.query : "Choose a wallpaper"
                        font.pixelSize: 18
                        font.bold: true
                    }
                    T {
                        y: 5
                        anchors.right: parent.right
                        text: desk.matches.length + " images   ·   Type to filter"
                        color: desk.p.dim
                        font.pixelSize: 12
                    }
                    Row {
                        y: 40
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
                                        source: desk.opening && desk.shownPage === 2 ? (tile.info?.image || "") : ""
                                        sourceSize.width: 260
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: -14
                                        radius: 27
                                        color: "transparent"
                                        border.width: 14
                                        border.color: tile.color
                                    }
                                    I {
                                        x: 139
                                        y: 6
                                        width: 36
                                        height: 36
                                        text: ""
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
                                T {
                                    y: 176
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.info?.name || ""
                                    color: tile.active ? desk.p.bg : desk.p.fg
                                    width: 176
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Hit {
                                    onPositionChanged: desk.selected = tile.pos
                                    onClicked: desk.applyCard(tile.pos)
                                    onWheel: e => desk.step(e.angleDelta.y < 0 ? 1 : -1)
                                }
                            }
                        }
                    }
                    T {
                        y: 111
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !desk.matches.length
                        text: desk.query ? "No matches" : "Loading…"
                    }
                    T {
                        y: 264
                        text: "←   →    Browse       Enter    Apply       Esc    Close"
                        color: desk.p.dim
                        font.pixelSize: 12
                    }
                    B {
                        y: 255
                        anchors.right: parent.right
                        label: "Open folder"
                        glyph: "󰉋"
                        height: 34
                        width: 130
                        onPressed: desk.launch("folder")
                    }
                }
                Item {
                    visible: desk.shownPage === 3
                    y: 54
                    width: parent.width
                    height: 256
                    T {
                        text: (desk.stats.user || "user") + "@" + (desk.stats.host || "arch")
                        font.pixelSize: 23
                        font.bold: true
                    }
                    T {
                        y: 6
                        anchors.right: parent.right
                        text: "Linux  " + (desk.stats.kernel || "")
                        color: desk.p.dim
                    }
                    Grid {
                        y: 46
                        columns: 2
                        spacing: 10
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                readonly property var entry: [[desk.netIcon, "Local address", desk.stats.ip || "—", "network"], [desk.batIcon, "Power", desk.bat + "   " + (desk.stats.status || ""), "battery"], ["󰘚", "Memory", (desk.stats.ram || "—") + "  /  " + (desk.stats.total || "—"), "monitor"], ["󰅐", "Uptime", Math.floor((desk.stats.uptime || 0) / 60) + "h  " + ((desk.stats.uptime || 0) % 60) + "m", "monitor"]][index]
                                width: 297
                                height: 67
                                radius: 15
                                color: h.containsMouse ? desk.p.line : desk.p.panel
                                I {
                                    x: 16
                                    height: 67
                                    text: parent.entry[0]
                                    font.pixelSize: 20
                                }
                                T {
                                    x: 54
                                    y: 11
                                    text: parent.entry[1]
                                    font.pixelSize: 11
                                    color: desk.p.dim
                                }
                                T {
                                    x: 54
                                    y: 30
                                    text: parent.entry[2]
                                    font.pixelSize: 15
                                    width: 233
                                }
                                Hit {
                                    id: h
                                    onClicked: desk.launch(parent.entry[3])
                                }
                            }
                        }
                    }
                    Row {
                        y: 207
                        spacing: 10
                        B {
                            label: desk.stats.private ? "Show IP" : "Hide IP"
                            glyph: "󰈉"
                            width: 110
                            onPressed: desk.invoke("privacy", "")
                        }
                        B {
                            label: desk.stats.quiet ? "Resume" : "Quiet"
                            glyph: "󰂛"
                            width: 108
                            onPressed: desk.invoke("quiet", "")
                        }
                        B {
                            label: "Audio"
                            glyph: desk.audioIcon
                            width: 96
                            onPressed: desk.launch("audio")
                        }
                        B {
                            label: "Shortcuts"
                            glyph: ""
                            width: 113
                            onPressed: desk.launch("help")
                        }
                        B {
                            label: desk.awake ? "Awake" : "Keep awake"
                            glyph: "󰅶"
                            width: 131
                            primary: desk.awake
                            onPressed: desk.invoke("awake", "")
                        }
                    }
                }
            }
        }
    }
}
