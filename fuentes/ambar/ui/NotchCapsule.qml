pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: capsule
    required property var paletteData
    required property var options
    readonly property int inset: 10
    readonly property real alpha: (options.opacity ?? 100) / 100
    y: 6
    height: 36
    radius: Math.min(13, options.shape ?? 18)
    antialiasing: true
    border.width: 1
    border.color: Qt.alpha(paletteData.line, 0.52 * alpha)
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.alpha(capsule.paletteData.bg, capsule.alpha) }
        GradientStop { position: 1; color: Qt.alpha(capsule.paletteData.deep, capsule.alpha) }
    }
}
