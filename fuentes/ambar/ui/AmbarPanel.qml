import QtQuick

Rectangle {
    id: panel
    required property var p
    radius: 23
    border.width: 1
    border.color: Qt.alpha(p.line, 0.8)
    gradient: Gradient {
        GradientStop { position: 0; color: panel.p.bg }
        GradientStop { position: 1; color: panel.p.deep }
    }
}
