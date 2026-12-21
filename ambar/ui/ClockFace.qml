pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: face
    property date now: new Date()
    property string style: "flower"
    property string family: "Inter"
    property bool hour12: false
    property bool animateDial: false
    property color ink: "#f7f5f6"
    property color tint: "#eadce4"
    property color paper: "#a027232b"
    readonly property real span: Math.min(width,height)
    readonly property bool plain: style === "type"
    readonly property int hour: now.getHours()
    readonly property int minute: now.getMinutes()
    Canvas {
        id: dial
        objectName: "clockContour"
        RotationAnimator on rotation {
            objectName: "petalRotation"
            running: face.animateDial && dial.visible && (face.style === "flower" || face.style === "bloom")
            from: 0; to: 360
            loops: Animation.Infinite
            duration: 120000
        }
        anchors.centerIn: parent
        width: face.span
        height: width
        visible: !face.plain
        property string contour: face.style
        property color dye: face.paper
        onContourChanged: requestPaint()
        onDyeChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0,0,width,height);
            ctx.beginPath();
            const n = contour === "flower" ? 12 : contour === "bloom" ? 6 : 0;
            for (let i=0; i<=480; ++i) {
                const t = i * Math.PI / 240;
                const r = width * (n ? 0.468 + (n === 6 ? 0.029 : 0.021) * Math.cos(t*n) : 0.48);
                const x = width/2 + Math.sin(t) * r;
                const y = height/2 - Math.cos(t) * r;
                if (i) ctx.lineTo(x,y); else ctx.moveTo(x,y);
            }
            ctx.closePath();
            ctx.fillStyle = dye;
            ctx.fill();
        }
    }
    Repeater {
        model: face.plain ? 0 : 2
        Rectangle {
            id: hand
            required property int index
            width: face.span * (index ? 0.041 : 0.053)
            height: face.span * (index ? 0.365 : 0.248)
            color: face.tint
            opacity: index ? 0.25 : 0.19
            radius: width / 2
            x: (face.width-width)/2
            y: face.height/2-height+width/2
            transform: Rotation {
                origin.x: hand.width/2
                origin.y: hand.height-hand.width/2
                angle: hand.index ? face.minute*6+face.now.getSeconds()/10 : (face.hour%12)*30+face.minute/2
            }
        }
    }
    Rectangle {
        visible: !face.plain
        width: face.span * 0.062
        height: width
        radius: width/2
        color: face.tint
        opacity: 0.45
        x: (face.width-width)/2 + Math.sin(face.now.getSeconds()*Math.PI/30)*face.span*0.377
        y: (face.height-height)/2 - Math.cos(face.now.getSeconds()*Math.PI/30)*face.span*0.377
    }
    Column {
        anchors.centerIn: parent
        Repeater {
            model: 2
            Text {
                required property int index
                width: face.span
                height: face.span * (face.plain ? 0.364 : 0.235)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: face.ink
                opacity: !index && !face.plain ? 0.81 : 1
                font.family: face.family
                font.weight: Font.DemiBold
                font.letterSpacing: -0.007*face.span
                font.pixelSize: Math.round(face.span * (face.plain ? 0.385 : 0.207))
                text: String(index ? face.minute : (face.hour12 ? (face.hour%12 || 12) : face.hour)).padStart(2,"0")
            }
        }
    }
}
