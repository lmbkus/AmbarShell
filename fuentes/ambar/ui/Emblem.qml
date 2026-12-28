pragma ComponentBehavior: Bound
import QtQuick
import "AmbarGlyphs.js" as Glyphs

Item {
    id: icon
    required property string symbol
    property color color: "#eef2fa"
    property font font: Qt.font({pixelSize: 18})
    property int horizontalAlignment: Text.AlignHCenter
    property int verticalAlignment: Text.AlignVCenter
    readonly property int size: Math.max(1, font.pixelSize)
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Canvas {
        id: drawing
        width: Math.min(icon.width, icon.size)
        height: Math.min(icon.height, icon.size)
        x: icon.horizontalAlignment === Text.AlignLeft ? 0 : icon.horizontalAlignment === Text.AlignRight
            ? icon.width - width : (icon.width - width) / 2
        y: icon.verticalAlignment === Text.AlignTop ? 0 : icon.verticalAlignment === Text.AlignBottom
            ? icon.height - height : (icon.height - height) / 2
        visible: !!icon.symbol
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: icon
            function onColorChanged() { if (drawing.visible) drawing.requestPaint(); }
            function onSymbolChanged() { drawing.requestPaint(); }
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const ratio = Math.min(width,height) / 24;
            if (ratio <= 0) return;
            ctx.translate((width - 24 * ratio) / 2, (height - 24 * ratio) / 2);
            ctx.scale(ratio, ratio);
            ctx.lineWidth = 1.65;
            ctx.lineCap = "round";
            ctx.lineJoin = "bevel";
            ctx.strokeStyle = icon.color;
            Glyphs.draw(ctx, icon.symbol);
        }
    }
}
