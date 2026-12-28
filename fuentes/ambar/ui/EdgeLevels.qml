pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: feedback
    required property var p
    property int volume: -1
    property int brightness: -1
    property bool muted: false
    property bool allowed: true
    property int linger: 1350
    property int speed: 0
    property string kind: ""
    property string displayedKind: ""
    property real reveal: 0
    property bool heldAtNotch: false
    readonly property bool light: displayedKind === "light"
    readonly property bool holding: heldAtNotch || slider.adjusting
    signal setTo(string kind, int percent)

    function show(control) {
        if (!allowed || linger <= 0 || (control === "light" ? brightness < 0 : volume < 0))
            return;
        if (holding && kind !== control)
            return;
        kind = control;
        if (!holding) hideDelay.restart();
    }
    function hold(control, active) {
        if (active) show(control);
        if (kind === control) heldAtNotch = active;
    }
    function dismiss() {
        kind = "";
        heldAtNotch = false;
        hideDelay.stop();
    }
    onKindChanged: {
        if (kind) displayedKind = kind;
        Motion.retarget(revealMotion, reveal, kind ? 1 : 0, speed * (kind ? 1 : 0.78));
    }
    onSpeedChanged: if (!speed) Motion.retarget(revealMotion, reveal, kind ? 1 : 0, 0)
    NumberAnimation {
        id: revealMotion
        target: feedback
        property: "reveal"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
    }
    onAllowedChanged: if (!allowed) dismiss()
    onLingerChanged: if (linger <= 0) dismiss()
    onHoldingChanged: {
        if (holding) hideDelay.stop();
        else if (kind !== "") hideDelay.restart();
    }

    anchors.right: true
    implicitWidth: 70
    implicitHeight: Math.min(224, screen?.height || 224)
    visible: kind !== "" || reveal > 0
    mask: Region {
        width: feedback.kind ? feedback.width : 0
        height: feedback.kind ? feedback.height : 0
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ambar-levels"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Timer {
        id: hideDelay
        interval: Math.max(1, feedback.linger)
        onTriggered: feedback.dismiss()
    }

    Rectangle {
        anchors.fill: parent
        opacity: feedback.reveal
        transform: Translate { x: 20 * (1 - feedback.reveal) }
        color: feedback.p.bg
        topLeftRadius: 27
        bottomLeftRadius: 27
        topRightRadius: 0
        bottomRightRadius: 0
        LevelControl {
            id: slider
            enabled: !!feedback.kind
            anchors.fill: parent
            anchors.margins: 10
            orientation: Qt.Vertical
            p: feedback.p
            symbol: feedback.light ? "sun" : feedback.muted ? "volume-x" : "volume-2"
            label: feedback.light ? "Brightness" : "Volume"
            minimum: feedback.light ? 3 : 0
            value: feedback.light ? feedback.brightness : feedback.muted ? 0 : feedback.volume
            onSetTo: percent => { if (feedback.kind) feedback.setTo(feedback.kind, percent); }
        }
    }
}
