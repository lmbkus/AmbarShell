pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: dial
    property date now: new Date()
    property color tint: "#ffb460"
    property color ink: "#fff2ed"
    property bool smoothSeconds: true
    property string family: "Inter"
    property real second: 0
    radius: width/2
    color: "#b0221f28"
    function sync() {
        sweep.stop();
        const fraction = now.getMilliseconds()/1000;
        second = 6*(now.getSeconds()+fraction);
        if (smoothSeconds && visible) {
            sweep.to = 6*(now.getSeconds()+1);
            sweep.duration = Math.round((1-fraction)*1000);
            sweep.start();
        }
    }
    onNowChanged: sync()
    onVisibleChanged: sync()
    Component.onCompleted: sync()
    NumberAnimation { id: sweep; target: dial; property: "second"; easing.type: Easing.Linear }
    Repeater {
        model: 12
        Item {
            id: mark
            required property int index
            anchors.fill: parent
            rotation: index * 30
            Rectangle {
                visible: mark.index % 3 !== 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.width*0.08
                width: parent.width*0.023; height: width; radius: width/2
                color: dial.ink; opacity: 0.62
            }
            Text {
                visible: mark.index % 3 === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.width*0.1 - height/2
                rotation: -mark.rotation
                text: mark.index || 12
                font.family: dial.family; font.pixelSize: dial.width*0.102; font.weight: Font.DemiBold
                color: dial.ink
            }
        }
    }
    Repeater {
        model: 3
        Item {
            id: hand
            required property int index
            anchors.fill: parent
            rotation: index === 2 ? dial.second : index === 1 ? dial.now.getMinutes()*6+dial.now.getSeconds()/10 : dial.now.getHours()*30+dial.now.getMinutes()/2
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: dial.height*[0.28,0.17,0.09][hand.index]
                width: Math.max(1.3,dial.width*[0.062,0.038,0.009][hand.index])
                height: dial.height*(hand.index === 2 ? 0.6 : 0.52)-y
                radius: width/2; color: hand.index === 1 ? dial.ink : dial.tint
            }
        }
    }
    Rectangle { anchors.centerIn: parent; width: parent.width*0.075; height: width; radius: width/2; color: dial.tint }
}
