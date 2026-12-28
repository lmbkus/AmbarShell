pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick
import "AmbarInk.js" as Ink
import QtQuick.Effects

Item {
    id: scene
    property bool authenticating: false
    property bool caps: false
    property var glance: ({})
    property var track: ({})
    property var levels: []
    signal playback(int action)
    onGlanceChanged: caps = !!glance.caps
    property real blend: authenticating ? 1 : 0
    Behavior on blend { NumberAnimation { duration: Math.min(260,scene.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    function prompt() {
        if (!active || approved || busy) return;
        authenticating = true;
        secret.forceActiveFocus();
        idle.restart();
    }
    function home() {
        if (busy || approved || challenge) return;
        clearEntry();
        authenticating = false;
        idle.stop();
    }
    property var prefs: ({})
    property date now: new Date()
    property url wallpaper
    property color accent: "#f6b3af"
    readonly property var p: Ink.material(prefs.palette || {amber: accent}, prefs)
    property bool busy: false
    property bool failed: false
    property bool approved: false
    property bool challenge: false
    property bool active: true
    property var symbols: []
    property alias field: secret
    readonly property int speed: Motion.lockDuration(prefs)
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property real softness: prefs.lockBlur ?? 0.72
    readonly property int sampleScale: software ? Math.max(1,Math.round(34*softness)) : 1
    readonly property bool reduced: speed === 0
    readonly property real unit: Math.min(1.25, width / 660, height / 820)
    property real reveal: 0
    property real exitProgress: 0
    signal submit()
    function clearEntry() {
        secret.clear();
        secret.forceActiveFocus();
    }
    function updateSymbols(count) {
        let next = symbols.slice(0,count);
        while (next.length < count) {
            let v = Math.floor(Math.random()*6);
            if (v === next[next.length-1]) v = (v+1)%6;
            next.push(v);
        }
        symbols = next;
    }
    Component.onCompleted: {
        reveal = 1;
        secret.forceActiveFocus();
    }
    onApprovedChanged: if (approved) exitProgress = 1
    onFailedChanged: if (failed && !reduced) shake.restart()
    Behavior on reveal { NumberAnimation { duration: scene.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide } }
    Behavior on exitProgress { NumberAnimation { duration: scene.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide } }
    Rectangle { anchors.fill: parent; color: scene.p.deep }
    Image {
        anchors.fill: parent
        sourceSize: Qt.size(Math.max(1, scene.width), Math.max(1, scene.height))
        source: scene.software && scene.softness ? scene.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: scene.approved
    }
    Image {
        id: background
        smooth: true
        opacity: scene.software ? 1-scene.exitProgress : 1
        anchors.fill: parent
        source: scene.wallpaper
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(Math.max(1,scene.width/scene.sampleScale),Math.max(1,scene.height/scene.sampleScale))
        asynchronous: true
        retainWhileLoading: true
        scale: 1.02 + (1-scene.reveal)*0.02 - scene.exitProgress*0.02
        layer.enabled: !scene.software && scene.softness > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 56
            blur: scene.softness*(1-scene.exitProgress)
            autoPaddingEnabled: false
        }
    }
    Rectangle {
        anchors.fill: parent
        color: scene.p.deep
        opacity: (scene.prefs.lockDim ?? 0.36)*(1-scene.exitProgress)
    }
    MouseArea {
        anchors.fill: parent
        property real startY
        onPressed: m => startY = m.y
        onReleased: m => { if (startY-m.y > 36*scene.unit) scene.prompt(); }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: status.width + 42
        height: 42
        scale: scene.unit
        transformOrigin: Item.Top
        bottomLeftRadius: 19
        bottomRightRadius: 19
        color: scene.p.bg
        opacity: 1 - scene.exitProgress
        visible: scene.prefs.lockStatus !== false
        Row {
            id: status
            anchors.centerIn: parent
            spacing: 10
            Emblem { symbol: "lock-keyhole"; color: scene.p.focus; font.pixelSize: 17 }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                color: scene.p.fg
                textFormat: Text.PlainText
                text: [scene.glance.link === "wifi" ? "Wi-Fi" : scene.glance.link === "lan" ? "Ethernet" : "",
                       scene.glance.pct != null && scene.glance.pct >= 0 ? scene.glance.pct + "% " + (scene.glance.state || "") : ""].filter(Boolean).join("    ·    ") || "AMBAR"
            }
        }
    }
    Item {
        id: group
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1-scene.reveal)*23*scene.unit
        width: 510
        readonly property real faceSize: Math.min(scene.prefs.lockSize || 308, 660-glanceStack.height)
        height: faceSize + 75 + (1-scene.blend)*glanceStack.height + 70*scene.blend
        scale: scene.unit*(1-0.1*scene.exitProgress)
        opacity: scene.reveal*Math.max(0,1-2.8*scene.exitProgress)
        Behavior on height { enabled: !scene.authenticating && scene.blend === 0; NumberAnimation { duration: Math.min(210,scene.speed) } }
        Item {
            width: group.faceSize; height: width
            anchors.horizontalCenter: parent.horizontalCenter
            Rectangle {
                anchors.fill: parent
                anchors.margins: -7
                visible: !!scene.prefs.lockAnalog
                radius: width / 2
                color: "transparent"
                border.color: Qt.alpha(scene.p.focus, 0.55)
            }
            ClockFace {
                anchors.fill: parent; visible: !scene.prefs.lockAnalog
                family: scene.prefs.lockFont || "Inter"
                style: scene.prefs.lockFace || "flower"
                now: scene.now; hour12: scene.prefs.hour12 ?? false
                tint: scene.p.amber; ink: scene.p.fg; paper: Qt.alpha(scene.p.bg, 0.94)
            }
            Analog {
                anchors.fill: parent; visible: !!scene.prefs.lockAnalog
                family: scene.prefs.lockFont || "Inter"; tint: scene.p.amber; ink: scene.p.fg; color: Qt.alpha(scene.p.bg, 0.94); now: scene.now
                smoothSeconds: !scene.reduced && !scene.prefs.economy
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: group.faceSize + 19
            width: dateLabel.implicitWidth + 36
            height: 38
            radius: 14
            color: Qt.alpha(scene.p.bg, 0.94)
            border.color: scene.p.line
            Text {
                id: dateLabel
                anchors.centerIn: parent
                font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold
                text: Qt.formatDate(scene.now,"dddd, d MMMM")
                color: scene.p.fg
            }
        }
        Glance {
            id: glanceStack
            anchors.horizontalCenter: parent.horizontalCenter
            y: group.faceSize+68
            opacity: 1-scene.blend; enabled: !scene.authenticating
            prefs: scene.prefs; details: scene.glance; track: scene.track
            now: scene.now; levels: scene.levels; tint: scene.p.amber; p: scene.p; speed: scene.speed
            onPlayback: action => scene.playback(action)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: group.faceSize+128
            visible: scene.caps && scene.authenticating
            text: "Caps Lock"; color: scene.p.focus; font.pixelSize: 15
        }
        Rectangle {
            id: capsule
            opacity: scene.blend
            y: group.faceSize+68+24*(1-scene.blend)
            property real offset: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: offset
            width: 262
            height: 48
            radius: 16
            color: scene.p.bg
            border.color: scene.failed && !secret.length ? scene.p.coral : scene.p.focus
            Emblem {
                x: 15; anchors.verticalCenter: parent.verticalCenter
                symbol: "lock-keyhole"; color: capsule.border.color
            }
            Behavior on color { ColorAnimation { duration: scene.reduced ? 0 : 145 } }
            SequentialAnimation on offset {
                id: shake
                running: false
                NumberAnimation { to: -7; duration: 45 }
                NumberAnimation { to: 6; duration: 70 }
                NumberAnimation { to: -3; duration: 60 }
                NumberAnimation { to: 0; duration: 55 }
            }
            TextInput {
                id: secret
                objectName: "secretInput"
                anchors.fill: parent
                focus: true
                readOnly: !scene.active || scene.busy || scene.approved
                echoMode: TextInput.NoEcho
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                cursorVisible: false
                color: "transparent"
                selectionColor: "transparent"
                selectedTextColor: "transparent"
                cursorDelegate: Item {}
                selectByMouse: false
                onLengthChanged: { scene.updateSymbols(length); idle.restart(); }
                Timer { id: idle; interval: 30000; onTriggered: scene.home() }
                Keys.priority: Keys.BeforeItem
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape) {
                        scene.home();
                        e.accepted = true;
                        return;
                    }
                    if (e.key === Qt.Key_CapsLock && !e.isAutoRepeat) scene.caps = !scene.caps;
                    scene.prompt();
                    e.accepted = false;
                }
                onAccepted: if (!readOnly && length > 0) scene.submit()
            }
            Text {
                anchors.centerIn: parent
                visible: !secret.length
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
                color: scene.p.soft
                text: scene.busy ? "•••" : scene.challenge ? "Authentication code" : scene.failed ? "Try again" : "Password"
            }
            Row {
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: Math.min(15,scene.symbols.length)
                    Item {
                        id: mark
                        required property int index
                        readonly property int kind: scene.prefs.lockSymbols === "dots" ? 0 : scene.symbols[index + Math.max(0,scene.symbols.length-15)] || 0
                        width: 10
                        height: width
                        NumberAnimation on scale { from: 0.25; to: 1; duration: scene.reduced ? 0 : 160; easing.type: Easing.OutCubic }
                        Canvas {
                            anchors.fill: parent
                            property int shape: mark.kind
                            onShapeChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onPaint: {
                                const ctx=getContext("2d");
                                ctx.clearRect(0,0,width,height);
                                ctx.beginPath();
                                const n=[0,3,4,5,4,3][shape];
                                if (!n) ctx.arc(width/2,height/2,width*0.44,0,Math.PI*2);
                                else for (let i=0;i<n;i++) {
                                    const angle=2*Math.PI*i/n + [0,0,0,0,Math.PI/4,Math.PI][shape];
                                    const r=width*(shape === 4 ? 0.55 : 0.49);
                                    const x=width/2+r*Math.sin(angle);
                                    const y=height/2-r*Math.cos(angle)+(shape===1 ? height*0.08 : shape===5 ? -height*0.08 : 0);
                                    if (i) ctx.lineTo(x,y); else ctx.moveTo(x,y);
                                }
                                ctx.closePath();
                                ctx.fillStyle=scene.p.amber;
                                ctx.fill();
                            }
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: 123*scene.unit
        height: width
        radius: width*0.32
        color: scene.p.bg
        visible: scene.approved && !scene.reduced
        opacity: Math.max(0, Math.min(1,(scene.exitProgress-0.22)*5,(1-scene.exitProgress)*3))
        scale: 1.28-0.53*scene.exitProgress
        Rectangle {
            width: parent.width*0.275
            height: parent.width*0.31
            radius: width/2
            color: "transparent"
            border.width: 5*scene.unit
            border.color: scene.p.focus
            x: parent.width*(0.3625+Math.max(0,scene.exitProgress-0.49)*0.52)
            y: parent.width*0.255
        }
        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: parent.width*0.079
            width: parent.width*0.41
            height: parent.width*0.32
            color: scene.p.bg
            border.width: 5*scene.unit
            border.color: scene.p.focus
            radius: 7*scene.unit
            Rectangle { width: 8*scene.unit; height: width; radius: width/2; color: scene.p.focus; anchors.centerIn: parent }
        }
    }
}
