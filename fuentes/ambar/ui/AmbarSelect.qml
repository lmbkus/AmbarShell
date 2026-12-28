pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls
import "Motion.js" as Motion

Controls.ComboBox {
    id: choice
    required property var p
    property int motion: 0
    readonly property var hostWindow: Window.window

    implicitHeight: 38
    leftPadding: 12
    rightPadding: 9
    topPadding: 0
    bottomPadding: 0
    font.pixelSize: 13
    font.weight: Font.Medium
    hoverEnabled: true
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
        radius: 10
        border.width: 1
        border.color: choice.down || choice.visualFocus ? choice.p.focus : choice.p.line
        color: choice.down ? choice.p.selected : choice.hovered ? choice.p.hover : choice.p.control
        Behavior on color { ColorAnimation { duration: choice.motion } }
    }

    contentItem: Text {
        text: choice.displayText
        font: choice.font
        rightPadding: choice.indicator.width + 8
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        color: choice.enabled ? choice.p.fg : choice.p.dim
    }

    indicator: Emblem {
        x: choice.width - width - choice.rightPadding
        anchors.verticalCenter: parent.verticalCenter
        width: 19
        height: 19
        symbol: "chevron-down"
        font.pixelSize: 19
        color: choice.down || choice.visualFocus ? choice.p.focus : choice.p.dim
        rotation: choice.down ? 180 : 0
        Behavior on rotation {
            NumberAnimation { duration: choice.motion; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.glide }
        }
    }

    delegate: Controls.ItemDelegate {
        id: row
        required property int index
        readonly property bool chosen: choice.currentIndex === index
        objectName: "selectOption-" + index
        width: options.width - 5
        height: 36
        leftPadding: 10
        rightPadding: 30
        text: choice.textAt(index)
        font: choice.font
        highlighted: choice.highlightedIndex === index
        hoverEnabled: true
        Accessible.selected: chosen

        background: Rectangle {
            radius: 8
            color: row.highlighted || row.hovered ? choice.p.hover : row.chosen ? choice.p.selected : "transparent"
            border.color: row.highlighted ? choice.p.line : "transparent"
        }
        contentItem: Text {
            text: row.text
            font: row.font
            color: choice.p.fg
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        Emblem {
            visible: row.chosen
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            symbol: "check"
            font.pixelSize: 16
            color: choice.p.focus
        }
    }

    popup: Controls.Popup {
        id: menu
        transformOrigin: Item.TopLeft
        scale: {
            if (!visible) return 1;
            let factor = 1;
            for (let item = choice; item; item = item.parent) factor *= item.scale;
            return factor;
        }
        y: {
            const below = choice.height + 5;
            const window = choice.hostWindow;
            if (!visible || !window) return below;
            const top = choice.mapToItem(null, 0, 0).y;
            const roomAbove = top - 5 * scale - margins;
            const roomBelow = window.height - top - below * scale - margins;
            return roomBelow < height * scale && roomAbove > roomBelow ? -height - 5 : below;
        }
        width: choice.width
        padding: 5
        margins: 8
        height: 2 * padding + Math.min(5, choice.count) * 36
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: choice.motion } }
        exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Math.round(choice.motion / 2) } }
        background: Rectangle {
            radius: 12
            color: choice.p.panel
            border.color: choice.p.line
        }
        contentItem: ListView {
            id: options
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: menu.visible ? choice.delegateModel : null
            currentIndex: choice.highlightedIndex
            highlightMoveDuration: 0
            Controls.ScrollIndicator.vertical: Controls.ScrollIndicator {
                padding: 0
                contentItem: Rectangle { implicitWidth: 2; radius: 1; color: choice.p.dim }
            }
        }
    }
}
