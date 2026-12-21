pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    required property var paletteData
    required property var options
    y: 8
    height: 36
    color: Qt.alpha(paletteData.bg, (options.opacity ?? 100) / 100)
    radius: options.shape ?? 18
    border.width: 1
    border.color: Qt.alpha(paletteData.fg, 0.09)
}
