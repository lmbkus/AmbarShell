pragma ComponentBehavior: Bound
import QtQuick

Text {
    required property var paletteData
    font.family: "Inter"
    font.pixelSize: 13
    font.weight: Font.DemiBold
    color: paletteData.fg
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
