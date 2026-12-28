pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick
import QtQuick.Effects

Item {
    id: wall
    property string requested: ""
    property color accent: "#ffb460"
    property bool hold: false
    property int sweepTime: 780
    property string effect: "circle"
    property string transitionStyle: "circle"
    property int current: -1
    property int incoming: -1
    property real progress: 0
    property color edge: accent
    readonly property bool moving: sweep.running
    readonly property string displayed: current < 0 ? "" : plane(current).path
    readonly property bool ready: width > 0 && height > 0
    readonly property real aperture: Math.round(width * progress / 2) * 2
    clip: true

    function plane(number) {
        return number === 0 ? first : second;
    }
    function request() {
        if (!ready || moving || !requested)
            return;
        if (requested === displayed) {
            if (incoming >= 0) {
                plane(incoming).path = "";
                incoming = -1;
            }
            return;
        }
        incoming = current === 0 ? 1 : 0;
        const target = plane(incoming);
        if (target.path === requested) {
            startIfReady();
        } else {
            target.path = requested;
        }
    }
    function startIfReady() {
        if (moving || incoming < 0 || !ready)
            return;
        const target = plane(incoming);
        if (target.path !== requested || target.stateCode !== Image.Ready)
            return;
        if (current < 0 || sweepTime === 0) {
            commit();
            return;
        }
        if (hold)
            return;
        edge = accent;
        transitionStyle = effect;
        sweep.start();
    }
    function commit() {
        const old = current;
        current = incoming;
        incoming = -1;
        progress = 0;
        if (old >= 0)
            plane(old).path = "";
        if (requested !== displayed)
            changes.restart();
    }
    onRequestedChanged: changes.restart()
    onReadyChanged: if (ready)
        changes.restart()
    onHoldChanged: if (!hold)
        startIfReady()
    onSweepTimeChanged: {
        if (sweepTime === 0 && moving) {
            sweep.stop();
            commit();
        }
    }
    Component.onCompleted: changes.restart()
    Timer {
        id: changes
        interval: wall.current < 0 ? 1 : 65
        onTriggered: wall.request()
    }
    NumberAnimation {
        id: sweep
        target: wall
        property: "progress"
        from: 0
        to: 1
        duration: wall.sweepTime
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
        onFinished: wall.commit()
    }
    component Plane: Item {
        id: sheet
        required property int number
        property string path: ""
        readonly property int stateCode: photo.status
        readonly property bool entering: wall.incoming === number
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property bool split: wall.transitionStyle === "split"
        readonly property bool slide: wall.transitionStyle === "slide"
        readonly property bool zoom: wall.transitionStyle === "zoom"
        readonly property bool radial: entering && wall.transitionStyle === "circle" && wall.moving
            && GraphicsInfo.api !== GraphicsInfo.Software
        transform: Translate {
            x: sheet.slide ? (sheet.entering ? 1 - wall.progress : -wall.progress) * wall.width : 0
        }
        width: entering && split ? wall.aperture : wall.width
        opacity: entering && !slide && !split && !radial ? wall.progress : 1
        scale: zoom ? (entering ? 1.045-0.045*wall.progress : 1+0.02*wall.progress) : 1
        height: wall.height
        z: entering ? 1 : 0
        visible: wall.current === number || (entering && wall.progress > 0)
        clip: entering && split
        Image {
            id: photo
            width: wall.width
            height: wall.height
            x: (sheet.width - width) / 2
            visible: !sheet.radial
            source: sheet.path
            sourceSize: Qt.size(Math.max(1, wall.width), Math.max(1, wall.height))
            asynchronous: true
            cache: false
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: {
                if (status === Image.Ready)
                    Qt.callLater(wall.startIfReady);
                if (status === Image.Error && sheet.entering)
                    console.warn("Unable to load wallpaper");
            }
        }
        Loader {
            anchors.fill: parent
            active: sheet.radial
            sourceComponent: Item {
                id: reveal
                objectName: "wallpaperCircle"
                ShaderEffectSource {
                    id: photoTexture
                    anchors.fill: parent
                    sourceItem: photo
                    visible: false
                    live: false
                }
                Item {
                    id: circleMask
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.hypot(reveal.width, reveal.height) * wall.progress
                        height: width
                        radius: width / 2
                        antialiasing: true
                        color: "white"
                    }
                }
                MultiEffect {
                    anchors.fill: parent
                    autoPaddingEnabled: false
                    source: photoTexture
                    maskEnabled: true
                    maskSource: circleMask
                    maskThresholdMin: 0.2
                    maskSpreadAtMin: 0.25
                }
            }
        }
    }
    Plane {
        id: first
        number: 0
    }
    Plane {
        id: second
        number: 1
    }
    Repeater {
        model: 2
        Item {
            id: glint
            required property int index
            x: (wall.width + (index ? 1 : -1) * wall.aperture) / 2
            height: wall.height
            z: 2
            visible: wall.moving && wall.transitionStyle === "split"
            opacity: Math.min(1, wall.progress * 12, (1 - wall.progress) * 5)
            transform: Scale {
                xScale: glint.index ? -1 : 1
            }
            Rectangle {
                x: -20
                width: 72
                height: parent.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 0.28
                        color: Qt.alpha(wall.edge, 0.27)
                    }
                    GradientStop {
                        position: 1
                        color: "transparent"
                    }
                }
            }
            Rectangle {
                width: 2
                height: parent.height
                color: wall.edge
                opacity: 0.78
            }
        }
    }
}
