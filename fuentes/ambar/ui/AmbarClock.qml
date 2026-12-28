pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: clock
    required property date now
    required property string family
    required property color accent
    required property color ink
    required property int gradientStrength
    required property int shadowStrength
    required property bool hour12
    readonly property string stamp: Qt.formatTime(now, hour12 ? "hh:mm AP" : "HH:mm")
    readonly property string meridiem: hour12 ? Qt.formatTime(now, "AP") : ""
    readonly property string day: Qt.locale().toString(now, "ddd  d MMM").toUpperCase()
    objectName: "digitalClock"
    Accessible.role: Accessible.StaticText
    Accessible.name: day + " " + stamp

    Canvas {
        id: numerals
        width: parent.width
        height: 242
        property string time: clock.stamp
        property string family: clock.family
        property color startColor: Qt.tint(clock.accent, Qt.alpha(clock.ink, clock.gradientStrength / 60))
        property color endColor: clock.accent
        property int shadow: clock.shadowStrength
        onTimeChanged: requestPaint()
        onFamilyChanged: requestPaint()
        onStartColorChanged: requestPaint()
        onEndColorChanged: requestPaint()
        onShadowChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const gradient = ctx.createLinearGradient(0, 15, 0, height - 12);
            gradient.addColorStop(0, startColor);
            gradient.addColorStop(1, endColor);
            ctx.fillStyle = gradient;
            ctx.textAlign = "center";
            ctx.textBaseline = "alphabetic";
            if (shadow > 0) {
                ctx.shadowColor = Qt.rgba(0, 0, 0, shadow / 94);
                ctx.shadowOffsetY = 4;
                ctx.shadowBlur = shadow / 3;
            }
            function drawPair(text, bold, y) {
                ctx.save();
                ctx.font = (bold ? "bold " : "") + '139px "' + family + '"';
                const fit = Math.min(1, (width - 18) / Math.max(1, ctx.measureText(text).width));
                ctx.translate(width / 2, y);
                ctx.scale(fit, fit);
                ctx.fillText(text, 0, 0);
                ctx.restore();
            }
            drawPair(time.slice(0, 2), true, 116);
            drawPair(time.slice(3, 5), false, 226);
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 244; spacing: 9
        Emblem {
            anchors.verticalCenter: parent.verticalCenter
            symbol: "bloom"
            color: clock.ink
            font.pixelSize: 18
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: clock.day + (clock.hour12 ? "  " + clock.meridiem : "")
            color: clock.ink
            font.family: "Inter"
            font.weight: Font.Bold
            font.letterSpacing: 1.7
            font.pixelSize: 14
            width: Math.min(implicitWidth, clock.width - 46)
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 9
            elide: Text.ElideRight
        }
    }
}
