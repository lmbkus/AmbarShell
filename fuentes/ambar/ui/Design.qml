import QtQuick

QtObject {
    property var palette: ({})
    property int motion: 280
    readonly property string font: "Inter"
    readonly property string symbols: "JetBrainsMono Nerd Font"
    readonly property int icon: 19
    readonly property int gap: 8
    readonly property int radius: 16
    readonly property int ease: Easing.OutCubic
    readonly property int quick: motion > 0 ? Math.min(motion,165) : 0
    readonly property int panel: Math.min(motion,320)
    readonly property color tint: palette.amber || "#ffb460"
    readonly property color ink: palette.fg || "#ffedd5"
    function surface(selected, hovered, pressed) {
        return Qt.alpha(selected ? tint : ink,pressed ? 0.23 : selected ? 0.16 : hovered ? 0.1 : 0.035);
    }
}
