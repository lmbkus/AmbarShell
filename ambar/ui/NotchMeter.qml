pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: level
    required property var paletteData
    property string icon
    property string caption
    property string number
    property real value
    signal setTo(real v)
    signal toggle
    height: 54
    NotchIcon {
        paletteData: level.paletteData
        symbol: level.icon
        width: 21
        height: 22
        NotchHit {
            onClicked: level.toggle()
        }
    }
    NotchLabel {
        paletteData: level.paletteData
        x: 30
        height: 22
        text: level.caption
    }
    NotchLabel {
        paletteData: level.paletteData
        anchors.right: parent.right
        height: 22
        text: level.number
        color: level.paletteData.soft
        font.pixelSize: 12
    }
    Rectangle {
        y: 32
        width: parent.width
        height: 7
        radius: 4
        color: level.paletteData.line
        Rectangle {
            width: Math.max(0, Math.min(1, level.value)) * parent.width
            height: 7
            radius: 4
            color: level.paletteData.amber
        }
        NotchHit {
            anchors.margins: -5
            property int lastValue: -1
            function change(px) {
                const v = Math.max(0,Math.min(100,Math.round(100*(px-5)/parent.width)));
                if (v !== lastValue) level.setTo(v/100);
                lastValue = v;
            }
            onPressed: e => { lastValue = -1; change(e.x); }
            onPositionChanged: e => { if (pressed && level.caption === "Volume") change(e.x); }
            onReleased: e => change(e.x)
        }
    }
}
