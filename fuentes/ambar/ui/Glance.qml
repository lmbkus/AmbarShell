pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import QtQuick

Column {
    id: stack
    required property var prefs
    required property var details
    required property var track
    required property var levels
    required property date now
    required property var p
    required property color tint
    required property int speed
    signal playback(int action)
    spacing: 9
    width: 490
    Design { id: design; motion: stack.speed }
    move: Transition { NumberAnimation { properties: "y"; duration: design.quick; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
    component Line: Text {
        color: stack.p.fg
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: design.font; font.pixelSize: 16; font.weight: Font.Medium
        textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Line {
        width: parent.width; height: 24
        visible: !!stack.prefs.lockWeather && !!text
        text: stack.details.weather ? stack.details.weather + "   ·   " + (stack.prefs.weatherCity || "").split("|")[0] : ""
    }
    Rectangle {
        visible: !!stack.prefs.lockAgenda
        width: stack.width; height: stack.details.event ? 91 : 60
        color: Qt.alpha(stack.p.bg, 0.94); radius: 18; border.color: stack.p.line
        Row {
            y: 6; anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: 7
                Rectangle {
                    id: day
                    required property int index
                    readonly property date date: new Date(stack.now.getFullYear(),stack.now.getMonth(),stack.now.getDate()+index)
                    width: 65; height: 48; radius: 13
                    color: index ? "transparent" : stack.tint
                    Line {
                        anchors.centerIn: parent; font.pixelSize: 14
                        text: Qt.formatDate(day.date,"ddd\nd")
                        color: day.index ? stack.p.soft : stack.p.ink
                    }
                }
            }
        }
        Line { x: 15; y: 60; width: parent.width-30; text: stack.details.event || ""; font.pixelSize: 14 }
    }
    Rectangle {
        visible: !!stack.prefs.lockMedia && !!stack.track.title
        width: stack.width; height: 89; radius: 18; color: Qt.alpha(stack.p.bg, 0.94); border.color: stack.p.line
        Image {
            x: 14; y: 14; width: 60; height: 60; fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(128, 128)
            source: parent.visible && /^file:\/\//.test(stack.track.cover || "") ? stack.track.cover : ""
        }
        Line { x: 89; y: 20; width: 236; text: stack.track.title || ""; horizontalAlignment: Text.AlignLeft }
        Rectangle {
            x: 89; y: 57; width: 233; height: 4; radius: 2; color: stack.p.line
            Rectangle {
                height: parent.height; radius: 2; color: stack.tint
                width: parent.width*Math.min(1,Math.max(0,(stack.track.elapsed || 0)/(stack.track.length || 1)))
            }
        }
        Row {
            x: 338; y: 21; spacing: 2
            Repeater {
                model: ["skip-back",stack.track.playing ? "pause" : "play","skip-forward"]
                Rectangle {
                    id: button
                    required property string modelData
                    required property int index
                    width: 45; height: width; radius: 23
                    color: hit.pressed ? stack.p.hover : hit.containsMouse || index === 1 ? stack.p.selected : "transparent"
                    Emblem { anchors.centerIn: parent; color: stack.p.fg; font.pixelSize: 21; symbol: button.modelData }
                    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onClicked: stack.playback(button.index) }
                }
            }
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
        visible: !!stack.prefs.lockCava && !!stack.levels.length
        height: 34
        Repeater {
            model: 32
            Rectangle {
                required property int index
                width: 5; height: 3 + 30*(stack.levels[index] || 0); radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: stack.tint
                Behavior on height { NumberAnimation { duration: stack.speed ? 70 : 0 } }
            }
        }
    }
    Rectangle {
        property string last: ""
        property string notice: stack.prefs.lockAlerts === "titles" || stack.prefs.lockAlerts === "count" ? stack.details.notice || "" : ""
        onNoticeChanged: if (notice) last = notice
        opacity: notice ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: design.quick } }
        visible: opacity > 0
        width: parent.width; height: 43; color: Qt.alpha(stack.p.bg, 0.94); radius: 14; border.color: stack.p.line
        Line { anchors.fill: parent; anchors.margins: 10; text: parent.last; font.pixelSize: 14 }
    }
}
