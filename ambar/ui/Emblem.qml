import QtQuick
import "Glyphs.js" as Glyphs

Text {
    required property string symbol
    FontLoader { id: icons; source: "AmbarLucide.ttf" }
    text: icons.status === FontLoader.Ready ? Glyphs.icons[symbol] || "" : ""
    font.family: icons.name
    font.pixelSize: 18
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Accessible.ignored: true
}
