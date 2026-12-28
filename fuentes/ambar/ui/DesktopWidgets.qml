pragma ComponentBehavior: Bound
import QtQuick
import "AmbarInk.js" as Ink
import "Motion.js" as Motion
import "WidgetCatalog.js" as Catalog

Item {
    id: board
    signal command(string action, string argument)
    function target(key, enabled) {
        const index = Catalog.entries.findIndex(d => d[0] === key);
        return enabled && index >= 0 && tiles.count > index ? tiles.itemAt(index) : null;
    }
    readonly property Item soundTarget: target("sound",visible && !!layout.sound)
    readonly property Item lightTarget: target("brightness",visible && !!layout.brightness)
    readonly property Item musicTarget: target("music",visible && !!layout.music)
    property var preferences: ({})
    property var metrics: ({})
    property real dashboardReveal: 0
    property var levels: []
    property bool cavaMissing: false
    property var colors: ({bg:"#191615", fg:"#ffedd5", amber:"#ffb460", peach:"#ffd79b", green:"#bdd296"})
    property date now: new Date()
    property bool editing: false
    property string selected: ""
    readonly property var layout: preferences.widgetLayout || ({})
    readonly property real unit: Math.max(0.25,Math.min(1,width/1250,(height-72)/680))
    readonly property int entry: Motion.duration(preferences, preferences.widgetEntry ?? 360, 360)
    readonly property color accent: colors.amber
    readonly property color subtle: Qt.alpha(colors.fg,0.71)
    readonly property real day: (now.getHours()*60+now.getMinutes())/1440
    readonly property int up: metrics.uptime || 0
    readonly property int memory: Math.min(100, Math.round((parseFloat(metrics.ram)||0)/(parseFloat(metrics.total)||1)*100))
    readonly property int monthStart: (new Date(now.getFullYear(),now.getMonth(),1).getDay()+6)%7
    readonly property int days: new Date(now.getFullYear(),now.getMonth()+1,0).getDate()
    signal placed(string name, int xPos, int yPos, int size)
    function pad(number) { return String(number).padStart(2,"0"); }
    function constrain(n) { return Math.max(0,Math.min(1000,Math.round(n))); }
    function position(v) { return constrain(preferences.widgetSnap === false ? v : Math.round(v/20)*20); }
    function content(key) {
        const m = metrics;
        switch(key) {
        case "temp": return [m.temperature != null ? m.temperature+"°C" : "—","CPU temperature",-1];
        case "memory": return [m.ram || "—","Memory",memory];
        case "cpu": return [m.cpu != null ? m.cpu+"%" : "—","Processor",m.cpu || 0];
        case "brightness": return [m.light >= 0 ? m.light+"%" : "—","Brightness",m.light ?? -1];
        case "disk": return [m.diskFree !== undefined ? m.diskFree+" GiB" : "—", "Free in home",100-(m.diskPercent ?? 100)];
        case "power": return [m.pct >= 0 ? m.pct+"%" : "AC", m.pct >= 0 ? m.status : "No battery",m.pct ?? 0];
        case "uptime": return [Math.floor(up/60)+"h "+pad(up%60)+"m","Since boot",-1];
        case "day": return [Math.floor(day*100)+"%",Qt.formatDate(now,"dddd"),day*100];
        case "sound": return [m.muted ? "Muted" : m.volume >= 0 ? m.volume+"%" : "—","Output",m.muted ? 0 : (m.volume ?? 0)];
        case "network": return [m.link === "wifi" ? "Wi-Fi" : m.link === "lan" ? "Ethernet" : "Offline","Connection",-1];
        case "world": return [pad(now.getUTCHours())+":"+pad(now.getUTCMinutes()),"Universal time",-1];
        case "space": return [pad(m.current || 1),m.layoutName || "Workspace",-1];
        default: return ["","",-1];
        }
    }
    component Copy: Text {
        required property string family
        font.family: family
        font.pixelSize: 14
        font.weight: Font.DemiBold
        color: board.colors.fg
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component Meter: Rectangle {
        id: meter
        property real value
        required property color tone
        color: Qt.alpha(board.colors.fg,0.12)
        height: 5
        radius: 3
        Rectangle {
            width: parent.width*Math.max(0,Math.min(1,meter.value/100))
            height: parent.height
            radius: 4
            color: meter.tone
            Behavior on width { NumberAnimation { duration: Math.min(board.entry, 155); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        }
    }
    Repeater {
        id: tiles
        model: Catalog.entries
        Loader {
            id: cell
            required property var modelData
            readonly property string key: modelData[0]
            readonly property var slot: board.layout[key] || [modelData[3],modelData[4],100]
            readonly property real ratio: board.unit*slot[2]/100
            readonly property real freeX: Math.max(1,board.width-width-56*board.unit)
            readonly property real freeY: Math.max(1,board.height-height-58-44*board.unit)
            readonly property var style: board.preferences.widgetStyles?.[key] || ({})
            readonly property color accent: style.color || board.accent
            readonly property bool stacked: key === "digital" && !!style.stacked
            readonly property int designWidth: stacked ? 204 : modelData[5]
            readonly property int designHeight: stacked ? 286 : modelData[6]
            readonly property bool bareClock: key === "digital" && !style.surface
            readonly property int tileOpacity: style.opacity ?? (bareClock ? 0 : (board.preferences.widgetOpacity ?? 82))
            readonly property color surface: style.surface || board.colors.bg
            readonly property color ink: style.surface && tileOpacity > 40 ? Ink.contrast(surface) : board.colors.fg
            readonly property color subtle: Qt.alpha(ink, 0.72)
            readonly property color accentInk: Ink.contrast(accent)
            readonly property int gradientStrength: board.preferences.widgetGradient ?? 18
            readonly property int shadowStrength: board.preferences.widgetShadow ?? 20
            readonly property string family: style.family || (key === "digital" ? board.preferences.digitalFont || "Inter" : "Inter")
            property real xDrag: -1
            property real yDrag: -1
            property bool finished: false
            active: !!board.layout[key]
            objectName: "cell-"+key
            visible: active
            width: designWidth * ratio
            height: designHeight * ratio
            x: board.unit*28+freeX*(xDrag>=0 ? xDrag : slot[0])/1000
            y: 58+board.unit*16+freeY*(yDrag>=0 ? yDrag : slot[1])/1000
            z: board.editing && board.selected === key ? 4 : 0
            onLoaded: finished = true
            onActiveChanged: if (!active) finished = false
            sourceComponent: Item {
                Rectangle {
                    id: tile
                    anchors.centerIn: parent
                    property real arrival: cell.finished ? 1 : 0
                    Behavior on arrival { NumberAnimation { duration: board.entry; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide } }
                    transform: Translate { y: 10 * (1 - tile.arrival) }
                    width: cell.designWidth
                    height: cell.designHeight
                    scale: cell.ratio * (0.97 + 0.03 * arrival)
                    opacity: cell.key === "digital" ? arrival * (1 - board.dashboardReveal) : arrival
                    objectName: "widgetTile-" + cell.key
                    color: "transparent"
                    radius: cell.key === "analog" ? width / 2
                        : board.preferences.widgetStyle === "square" ? 6 : board.preferences.widgetStyle === "round" ? 38 : 23
                    border.width: board.editing ? 2 : 0
                    border.color: board.selected === cell.key ? board.accent : Qt.alpha(board.colors.fg,0.34)
                    WidgetFinish {
                        objectName: "widgetFinish-" + cell.key
                        anchors.fill: parent
                        z: -1
                        radius: tile.radius
                        surface: cell.surface
                        accent: cell.accent
                        surfaceOpacity: cell.tileOpacity / 100
                        gradientStrength: cell.gradientStrength
                        shadowStrength: cell.shadowStrength
                    }
                    component TileCopy: Copy { color: cell.ink }
                    Loader {
                        anchors.fill: parent
                        sourceComponent: cell.stacked ? stackedClock : cell.key === "digital" ? digits : cell.key === "weather" ? climate : cell.key === "analog" ? hands : cell.key === "month" ? calendar : cell.key === "music" ? player : cell.key === "system" ? resourceTile : cell.key === "cava" || cell.key === "orbit" ? visualizer : cell.key === "vinyl" ? record : simple
                    }
                    Component {
                        id: visualizer
                        Spectrum {
                            animate: board.preferences.animations !== false && board.preferences.motion !== 0
                            orbit: cell.key === "orbit"
                            colors: Object.assign({}, board.colors, {fg: cell.ink, amber: cell.accent,
                                peach: Qt.lighter(cell.accent, 1.2)})
                            family: cell.family
                            levels: board.levels
                            unavailable: board.cavaMissing
                        }
                    }
                    Component {
                        id: record
                        Item {
                            Rectangle {
                                objectName: "vinylDisc"
                                readonly property alias spinning: rotationEffect.running
                                x: 13; y: 13; width: 118; height: 118; radius: 59
                                color: "#141215"
                                RotationAnimator on rotation {
                                    id: rotationEffect
                                    running: cell.visible && !!board.metrics.playing && !board.editing
                                        && board.preferences.animations !== false
                                        && board.preferences.motion !== 0 && !board.preferences.economy
                                    from: 0; to: 360; duration: 7200; loops: Animation.Infinite
                                }
                                Repeater {
                                    model: 8
                                    Rectangle {
                                        required property int index
                                        anchors.centerIn: parent
                                        width: 112-index*7; height: width; radius: width/2
                                        color: "transparent"; border.width: 1
                                        border.color: Qt.alpha(cell.ink,0.11)
                                    }
                                }
                                Rectangle {
                                    anchors.centerIn: parent; width: 49; height: width; radius: width/2
                                    color: cell.accent
                                    Rectangle { x: 13; y: 9; width: 23; height: 3; radius: 2; color: "#74141215" }
                                    Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 5; color: "#141215" }
                                }
                                Rectangle { x: 82; y: 19; rotation: 36; width: 3; height: 16; radius: 2; color: "#60ffffff" }
                            }
                            TileCopy { family: cell.family; x: 146; y: 33; width: 142; text: board.metrics.playing ? "PLAYING" : "PAUSED"; font.letterSpacing: 1.4; font.pixelSize: 10; color: cell.accent }
                            TileCopy { family: cell.family; x: 146; y: 57; width: 139; text: board.metrics.song || "Vinyl"; font.pixelSize: 16 }
                            TileCopy { family: cell.family; x: 146; y: 84; width: 139; text: board.metrics.artist || "—"; color: cell.subtle; font.pixelSize: 12 }
                        }
                    }
                    Component {
                        id: stackedClock
                        AmbarClock {
                            now: board.now
                            family: cell.family
                            accent: cell.style.color || (cell.tileOpacity > 40 ? cell.accent : board.colors.peach)
                            ink: cell.ink
                            gradientStrength: cell.gradientStrength
                            shadowStrength: cell.tileOpacity > 0 ? 0 : cell.shadowStrength
                            hour12: !!board.preferences.hour12
                        }
                    }
                    Component {
                        id: digits
                        Canvas {
                            objectName: "digitalClock"
                            readonly property string stamp: Qt.formatTime(board.now, board.preferences.hour12 ? "hh:mm AP" : "HH:mm")
                            readonly property string family: cell.family
                            readonly property color topInk: Qt.tint(cell.accent, Qt.alpha(cell.ink, cell.gradientStrength / 65))
                            readonly property int shadowStrength: cell.tileOpacity === 0 ? cell.shadowStrength : 0
                            readonly property color bottomInk: cell.accent
                            Accessible.role: Accessible.StaticText
                            Accessible.name: stamp
                            onStampChanged: requestPaint()
                            onFamilyChanged: requestPaint()
                            onTopInkChanged: requestPaint()
                            onBottomInkChanged: requestPaint()
                            onShadowStrengthChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.reset()
                                ctx.font = 'bold 112px "' + family + '"'
                                const fit = Math.min(1, (width - 8) / Math.max(1, ctx.measureText(stamp).width))
                                ctx.translate(width / 2, height / 2)
                                ctx.scale(fit, fit)
                                const gradient = ctx.createLinearGradient(0, -42, 0, 42)
                                gradient.addColorStop(0, topInk)
                                gradient.addColorStop(1, bottomInk)
                                ctx.fillStyle = gradient
                                if (shadowStrength > 0) {
                                    ctx.shadowColor = Qt.rgba(0, 0, 0, shadowStrength / 65)
                                    ctx.shadowOffsetY = 3
                                    ctx.shadowBlur = shadowStrength / 3
                                }
                                ctx.textAlign = "center"
                                ctx.textBaseline = "alphabetic"
                                ctx.fillText(stamp, 0, 40)
                            }
                        }
                    }
                    Component {
                        id: hands
                        Analog {
                            now: board.now; tint: cell.accent; ink: cell.ink
                            family: cell.family
                            color: "transparent"
                            smoothSeconds: board.preferences.animations !== false && !board.preferences.economy && board.preferences.motion !== 0
                        }
                    }
                    Component {
                        id: calendar
                        Item {
                            TileCopy { family: cell.family; x: 19; y: 15; text: Qt.formatDate(board.now,"MMMM"); font.pixelSize: 17 }
                            TileCopy { family: cell.family; anchors.right: parent.right; anchors.rightMargin: 20; y: 17; text: Qt.formatDate(board.now,"yyyy"); color: cell.accent }
                            Grid {
                                x: 15; y: 45; columns: 7
                                Repeater {
                                    model: 49
                                    Item {
                                        id: dateCell
                                        required property int index
                                        readonly property int day: index-6-board.monthStart
                                        readonly property bool today: index>=7 && day === board.now.getDate()
                                        width: 31; height: 23
                                        Rectangle { anchors.centerIn: parent; width: 23; height: 23; radius: 12; color: cell.accent; visible: dateCell.today }
                                        TileCopy {
                                            family: cell.family
                                            anchors.centerIn: parent
                                            font.pixelSize: 12
                                            text: dateCell.index<7 ? "MTWTFSS"[dateCell.index] : dateCell.day>0 && dateCell.day<=board.days ? dateCell.day : ""
                                            color: dateCell.index<7 ? cell.subtle : dateCell.today ? cell.accentInk : cell.ink
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Component {
                        id: player
                        Item {
                            Rectangle {
                                x: 15; y: 15; width: 88; height: 88; radius: 18
                                color: Qt.alpha(cell.accent,0.16)
                                Emblem { anchors.centerIn: parent; symbol: "music"; color: cell.accent; font.pixelSize: 32 }
                                Image {
                                    id: cover
                                    anchors.fill: parent
                                    source: board.metrics.cover || ""
                                    sourceSize.width: 180
                                    asynchronous: true
                                    visible: status === Image.Ready
                                    fillMode: Image.PreserveAspectCrop
                                    clip: true
                                }
                            }
                            TileCopy { family: cell.family; x: 120; y: 18; width: 175; text: board.metrics.playing ? "NOW PLAYING" : "MUSIC"; color: cell.accent; font.letterSpacing: 1.6; font.pixelSize: 10 }
                            TileCopy { family: cell.family; x: 120; y: 39; width: 172; text: board.metrics.song || "Nothing playing"; font.pixelSize: 16 }
                            TileCopy { family: cell.family; x: 120; y: 64; width: 168; text: board.metrics.artist || (board.metrics.song ? "Paused" : "Open a player"); color: cell.subtle; font.pixelSize: 12 }
                            Meter { tone: cell.accent; x: 120; y: 92; width: 165; value: board.metrics.duration ? (board.metrics.position || 0)/board.metrics.duration*100 : 0 }
                        }
                    }
                    Component {
                        id: resourceTile
                        Item {
                            Repeater {
                                model: 2
                                Item {
                                    required property int index
                                    readonly property int pct: index ? board.memory : (board.metrics.cpu ?? -1)
                                    x: 19; y: 16+index*45; width: 208; height: 38
                                    TileCopy { family: cell.family; text: parent.index ? "RAM" : "CPU"; font.pixelSize: 13 }
                                    TileCopy { family: cell.family; anchors.right: parent.right; text: parent.pct >= 0 ? parent.pct+"%" : "—"; color: cell.subtle; font.pixelSize: 13 }
                                    Meter { width: parent.width; y: 25; value: parent.pct; tone: parent.index && !cell.style.color ? (board.colors.green || cell.accent) : cell.accent }
                                }
                            }
                        }
                    }
                    Component {
                        id: climate
                        Item {
                            id: sky
                            readonly property string home: (board.preferences.weatherCity || "Off").split("|")[0]
                            readonly property string report: board.metrics.weather || ""
                            readonly property string condition: report.split("  ")[1] || ""
                            Emblem {
                                x: 17; y: 20
                                symbol: "cloud-sun"
                                color: cell.accent
                                font.pixelSize: 17
                            }
                            TileCopy {
                                family: cell.family
                                objectName: "weatherHome"
                                x: 43; y: 18; width: parent.width-60; height: 21
                                font.pixelSize: 13
                                text: sky.home === "Off" ? "Weather" : sky.home.split(", ")[0]
                            }
                            TileCopy {
                                family: cell.family
                                objectName: "weatherReading"
                                x: 16; y: 48; width: 102; height: 43; color: cell.accent
                                font.pixelSize: sky.report.includes("°") ? 30 : 14
                                text: sky.home === "Off" ? "—" : sky.report.split("  ")[0] || "…"
                            }
                            TileCopy {
                                family: cell.family
                                x: 118; y: 48; width: parent.width-135; height: 43
                                horizontalAlignment: Text.AlignRight
                                color: cell.subtle
                                font.pixelSize: 13
                                text: sky.home === "Off" ? "" : sky.condition
                            }
                        }
                    }
                    Component {
                        id: simple
                        Item {
                            id: simpleTile
                            readonly property var info: board.content(cell.key)
                            TileCopy { family: cell.family; x: 19; y: 17; font.pixelSize: 12; color: cell.subtle; text: simpleTile.info[1] || "" }
                            Emblem { anchors.right: parent.right; anchors.rightMargin: 18; y: 14; symbol: cell.modelData[2]; color: cell.accent; font.pixelSize: 19 }
                            TileCopy { family: cell.family; x: 18; y: 40; width: parent.width-33; font.pixelSize: 29; text: simpleTile.info[0] }
                            Meter { tone: cell.accent; x: 19; y: 89; width: parent.width-38; visible: simpleTile.info[2]>=0; value: simpleTile.info[2] }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !board.editing && ["brightness","sound","music"].includes(cell.key)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: m => {
                            if (cell.key === "music") board.command("play","");
                            else board.command(cell.key === "sound" ? "volume" : "light",String(Math.round(100*Math.max(0,Math.min(1,(m.x-19)/(width-38))))));
                        }
                        onWheel: e => {
                            if (!e.angleDelta.y) return;
                            const up = e.angleDelta.y > 0;
                            board.command(cell.key === "music" ? (up ? "next" : "prev") : cell.key === "sound" ? (up ? "up" : "down") : (up ? "brighter" : "darker"),"");
                        }
                    }
                    MouseArea {
                        id: dragger
                        anchors.fill: parent
                        enabled: board.editing
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property point origin
                        onPressed: mouse => {
                            board.selected = cell.key;
                            origin = mapToItem(board,mouse.x,mouse.y);
                        }
                        onPositionChanged: mouse => {
                            if (!pressed) return;
                            let p = mapToItem(board,mouse.x,mouse.y);
                            cell.xDrag = board.position(cell.slot[0]+(p.x-origin.x)*1000/cell.freeX);
                            cell.yDrag = board.position(cell.slot[1]+(p.y-origin.y)*1000/cell.freeY);
                        }
                        onReleased: {
                            if (cell.xDrag >= 0) board.placed(cell.key,cell.xDrag,cell.yDrag,cell.slot[2]);
                            cell.xDrag = cell.yDrag = -1;
                        }
                        onCanceled: cell.xDrag = cell.yDrag = -1
                        onWheel: wheel => board.placed(cell.key,cell.slot[0],cell.slot[1],Math.min(150,Math.max(65,cell.slot[2]+(wheel.angleDelta.y>0 ? 5 : -5))))
                    }
                }
            }
        }
    }
}
