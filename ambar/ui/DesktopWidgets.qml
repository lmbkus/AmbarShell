pragma ComponentBehavior: Bound
import QtQuick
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
        font.family: "Inter"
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
        property color tone: board.accent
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
            readonly property var info: board.content(key)
            property real xDrag: -1
            property real yDrag: -1
            property bool finished: false
            active: !!board.layout[key]
            objectName: "cell-"+key
            visible: active
            width: modelData[5]*ratio
            height: modelData[6]*ratio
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
                    Behavior on arrival { NumberAnimation { duration: board.entry; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                    transform: Translate { y: 12*(1-tile.arrival) }
                    width: cell.modelData[5]
                    height: cell.modelData[6]
                    scale: cell.ratio * (0.97 + 0.03 * arrival)
                    opacity: arrival
                    color: cell.key === "analog" ? "transparent" : Qt.alpha(board.colors.bg,(board.preferences.widgetOpacity ?? 82)/100)
                    radius: board.preferences.widgetStyle === "square" ? 6 : board.preferences.widgetStyle === "round" ? 38 : 23
                    border.width: board.editing ? 2 : 0
                    border.color: board.selected === cell.key ? board.accent : Qt.alpha(board.colors.fg,0.34)
                    Loader {
                        anchors.fill: parent
                        sourceComponent: cell.key === "weather" ? climate : cell.key === "analog" ? hands : cell.key === "month" ? calendar : cell.key === "music" ? player : cell.key === "system" ? resourceTile : cell.key === "cava" || cell.key === "orbit" ? visualizer : cell.key === "vinyl" ? record : simple
                    }
                    Component {
                        id: visualizer
                        Spectrum {
                            orbit: cell.key === "orbit"
                            colors: board.colors
                            levels: board.levels
                            unavailable: board.cavaMissing
                        }
                    }
                    Component {
                        id: record
                        Item {
                            Rectangle {
                                x: 13; y: 13; width: 118; height: 118; radius: 59
                                color: "#141215"
                                RotationAnimator on rotation {
                                    running: cell.visible
                                    paused: !board.metrics.playing
                                    from: 0; to: 360; duration: 7200; loops: Animation.Infinite
                                }
                                Repeater {
                                    model: 8
                                    Rectangle {
                                        required property int index
                                        anchors.centerIn: parent
                                        width: 112-index*7; height: width; radius: width/2
                                        color: "transparent"; border.width: 1
                                        border.color: Qt.alpha(board.colors.fg,0.11)
                                    }
                                }
                                Rectangle {
                                    anchors.centerIn: parent; width: 49; height: width; radius: width/2
                                    color: board.accent
                                    Rectangle { x: 13; y: 9; width: 23; height: 3; radius: 2; color: "#74141215" }
                                    Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 5; color: "#141215" }
                                }
                                Rectangle { x: 82; y: 19; rotation: 36; width: 3; height: 16; radius: 2; color: "#60ffffff" }
                            }
                            Copy { x: 146; y: 33; width: 142; text: board.metrics.playing ? "PLAYING" : "PAUSED"; font.letterSpacing: 1.4; font.pixelSize: 10; color: board.accent }
                            Copy { x: 146; y: 57; width: 139; text: board.metrics.song || "Vinyl"; font.pixelSize: 16 }
                            Copy { x: 146; y: 84; width: 139; text: board.metrics.artist || "—"; color: board.subtle; font.pixelSize: 12 }
                        }
                    }
                    Component {
                        id: hands
                        Analog {
                            now: board.now; tint: board.accent; ink: board.colors.fg
                            color: Qt.alpha(board.colors.bg,(board.preferences.widgetOpacity ?? 82)/100)
                            smoothSeconds: !board.preferences.economy && board.preferences.motion !== 0
                        }
                    }
                    Component {
                        id: calendar
                        Item {
                            Copy { x: 19; y: 15; text: Qt.formatDate(board.now,"MMMM"); font.pixelSize: 17 }
                            Copy { anchors.right: parent.right; anchors.rightMargin: 20; y: 17; text: Qt.formatDate(board.now,"yyyy"); color: board.accent }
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
                                        Rectangle { anchors.centerIn: parent; width: 23; height: 23; radius: 12; color: board.accent; visible: dateCell.today }
                                        Copy {
                                            anchors.centerIn: parent
                                            font.pixelSize: 12
                                            text: dateCell.index<7 ? "MTWTFSS"[dateCell.index] : dateCell.day>0 && dateCell.day<=board.days ? dateCell.day : ""
                                            color: dateCell.index<7 ? board.subtle : dateCell.today ? board.colors.bg : board.colors.fg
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
                                color: Qt.alpha(board.accent,0.16)
                                Emblem { anchors.centerIn: parent; symbol: "music"; color: board.accent; font.pixelSize: 32 }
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
                            Copy { x: 120; y: 18; width: 175; text: board.metrics.playing ? "NOW PLAYING" : "MUSIC"; color: board.accent; font.letterSpacing: 1.6; font.pixelSize: 10 }
                            Copy { x: 120; y: 39; width: 172; text: board.metrics.song || "Nothing playing"; font.pixelSize: 16 }
                            Copy { x: 120; y: 64; width: 168; text: board.metrics.artist || (board.metrics.song ? "Paused" : "Open a player"); color: board.subtle; font.pixelSize: 12 }
                            Meter { x: 120; y: 92; width: 165; value: board.metrics.duration ? (board.metrics.position || 0)/board.metrics.duration*100 : 0 }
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
                                    Copy { text: parent.index ? "RAM" : "CPU"; font.pixelSize: 13 }
                                    Copy { anchors.right: parent.right; text: parent.pct >= 0 ? parent.pct+"%" : "—"; color: board.subtle; font.pixelSize: 13 }
                                    Meter { width: parent.width; y: 25; value: parent.pct; tone: parent.index ? (board.colors.green || board.accent) : board.accent }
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
                                color: board.accent
                                font.pixelSize: 17
                            }
                            Copy {
                                objectName: "weatherHome"
                                x: 43; y: 18; width: parent.width-60; height: 21
                                font.pixelSize: 13
                                text: sky.home === "Off" ? "Weather" : sky.home.split(", ")[0]
                            }
                            Copy {
                                objectName: "weatherReading"
                                x: 16; y: 48; width: 102; height: 43; color: board.accent
                                font.pixelSize: sky.report.includes("°") ? 30 : 14
                                text: sky.home === "Off" ? "—" : sky.report.split("  ")[0] || "…"
                            }
                            Copy {
                                x: 118; y: 48; width: parent.width-135; height: 43
                                horizontalAlignment: Text.AlignRight
                                color: board.subtle
                                font.pixelSize: 13
                                text: sky.home === "Off" ? "" : sky.condition
                            }
                        }
                    }
                    Component {
                        id: simple
                        Item {
                            Copy { x: 19; y: 17; font.pixelSize: 12; color: board.subtle; text: cell.info[1] || "" }
                            Emblem { anchors.right: parent.right; anchors.rightMargin: 18; y: 14; symbol: cell.modelData[2]; color: board.accent; font.pixelSize: 19 }
                            Copy { x: 18; y: 40; width: parent.width-33; font.pixelSize: 29; text: cell.info[0] }
                            Meter { x: 19; y: 89; width: parent.width-38; visible: cell.info[2]>=0; value: cell.info[2] }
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
