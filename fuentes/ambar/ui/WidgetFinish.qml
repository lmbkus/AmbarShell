pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

Item {
    id: finish
    required property color surface
    required property color accent
    property real radius: 18
    property real surfaceOpacity: 0.82
    property int gradientStrength: 18
    property int shadowStrength: 20
    readonly property bool shadowed: shadowStrength > 0 && surfaceOpacity > 0
    readonly property bool hardware: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property color topTone: Qt.alpha(Qt.tint(surface, Qt.alpha(accent, gradientStrength / 100)), surfaceOpacity)
    readonly property color bottomTone: Qt.alpha(surface, surfaceOpacity)

    Loader {
        anchors.fill: parent
        active: finish.shadowed && finish.hardware
        sourceComponent: RectangularShadow {
            offset: Qt.vector2d(0, 4 + finish.shadowStrength / 12)
            radius: finish.radius
            blur: 5 + finish.shadowStrength / 2.4
            spread: 1
            color: Qt.rgba(0.03, 0.05, 0.09, finish.shadowStrength * finish.surfaceOpacity / 84)
            cached: true
        }
    }
    Repeater {
        model: finish.shadowed && !finish.hardware ? 4 : 0
        Rectangle {
            required property int index
            readonly property real spread: 2 + (index + 1) * finish.shadowStrength / 19
            anchors.fill: parent
            anchors.margins: -spread
            anchors.topMargin: 4 - spread
            anchors.bottomMargin: -spread - 4
            radius: finish.radius + spread
            color: Qt.rgba(0.03, 0.05, 0.09, finish.shadowStrength * finish.surfaceOpacity / 410)
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: finish.surfaceOpacity > 0
        radius: finish.radius
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0; color: finish.topTone }
            GradientStop { position: 1; color: finish.bottomTone }
        }
    }
}
