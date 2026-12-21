pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: mark
    property int kind: 0
    property color strokeColor: "#f8808a"
    property color baseColor: "#1d1010"
    Emblem {
        anchors.fill: parent
        visible: mark.kind !== 10
        font.pixelSize: Math.min(width, height)
        color: mark.strokeColor
        symbol: ["palette", "panel-top", "panel-left", "layout-grid", "zap", "bell", "audio-lines", "panels-top-left", "gauge", "rotate-ccw", "aperture", "x", "search", "check", "chevron-right", "clock", "wifi", "volume-2", "battery-medium", "cpu", "monitor", "calendar-days", "music", "hard-drive", "activity", "globe", "orbit", "disc-3", "cloud-sun", "thermometer", "sun", "memory-stick", "plus", "image", "wifi-off", "volume-x", "plug", "bell-off"][mark.kind] || ""
    }
    Loader {
        active: mark.kind === 10
        anchors.fill: parent
        sourceComponent: Component {
            Canvas {
                property color ink: mark.strokeColor
                property color paper: mark.baseColor
                onInkChanged: requestPaint()
                onPaperChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d");
                    g.reset();
                    g.scale(width / 24, height / 24);
                    g.translate(12,12);
                    g.fillStyle = ink;
                    for (let i=0; i<9; i++) {
                        g.rotate(2*Math.PI/9);
                        g.beginPath();
                        g.moveTo(0,0);
                        g.bezierCurveTo(-8,-11,0,-15,2,-9);
                        g.quadraticCurveTo(3,-5,0,0);
                        g.fill();
                    }
                    g.fillStyle = paper;
                    g.beginPath();
                    g.arc(0,0,3.8,0,Math.PI*2);
                    g.fill();
                }
            }
        }
    }
}
