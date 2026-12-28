pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

NotchCapsule {
    id: rail
    required property var apps
    required property int current
    property int restRoom: 260
    property int compactRoom: restRoom
    property real foldProgress: 0
    property bool folding: false
    property bool allowDetails: true
    property int hoveredSpace: 0
    readonly property var hoveredApps: apps[hoveredSpace]?.apps || []
    readonly property bool multiple: allowDetails && options.workspaceIcons !== false
        && hoveredSpace > 0 && hoveredApps.length > 1
    readonly property color tint: options.spaceTint && options.spaceTint !== "auto" ? options.spaceTint : paletteData.amber
    signal workspace(int number)
    objectName: "workspaces"
    x: inset

    function measure(room) {
        const pitch = room < 235 ? 19 : 23;
        const count = Math.max(1, Math.min(9, Math.floor((room - 2 * horizontalPadding) / pitch)));
        return { pitch, count, strip: count * pitch };
    }
    function captionRoom(room, strip) {
        const available = room - strip - 2 * horizontalPadding;
        return available >= 58 ? Math.min(available, 126) : 0;
    }
    function firstWorkspace(slots) {
        return Math.max(1, Math.min(Math.max(9, current) - slots + 1, current - Math.floor(slots / 2)));
    }
    function fold(start, end) {
        return start + (end - start) * foldProgress;
    }
    property int wheelDelta: 0
    function scroll(delta) {
        if (!delta) return;
        wheelReset.restart();
        wheelDelta = delta * wheelDelta < 0 ? delta : wheelDelta + delta;
        if (Math.abs(wheelDelta) < 120) return;
        workspace((current + (wheelDelta < 0 ? 9 : 7)) % 9 + 1);
        wheelDelta %= 120;
    }
    Timer { id: wheelReset; interval: 240; onTriggered: rail.wheelDelta = 0 }
    readonly property int horizontalPadding: 9
    readonly property var rest: measure(restRoom)
    readonly property var compact: measure(compactRoom)
    readonly property int first: firstWorkspace(rest.count)
    readonly property int compactFirst: firstWorkspace(compact.count)
    readonly property real pitch: fold(rest.pitch, compact.pitch)
    readonly property real stripWidth: fold(rest.strip, compact.strip)
    readonly property real offset: (compactFirst - first) * compact.pitch * foldProgress
    readonly property int transition: Motion.duration(options, 210, 135)
    readonly property int workspaceTime: Motion.workspaceDuration(options)
    readonly property int activeSlot: current - first
    readonly property string style: options.workspaceIndicator || "frame"
    readonly property bool below: style === "line" || style === "dot"
    readonly property bool showAppName: options.notchApp !== false && Object.keys(apps).length > 0
    readonly property string appName: apps[current]?.name || qsTr("Desktop")
    readonly property real captionWidth: showAppName ? fold(captionRoom(restRoom, rest.strip),
        captionRoom(compactRoom, compact.strip)) : 0
    width: stripWidth + 2 * horizontalPadding + captionWidth
    visible: width <= fold(restRoom, compactRoom) + 0.01

    Timer {
        id: revealDetails
        interval: 260
        onTriggered: details.active = rail.multiple
    }
    function refreshDetails() {
        details.active = false;
        if (multiple) revealDetails.restart();
        else revealDetails.stop();
    }
    onMultipleChanged: refreshDetails()
    onHoveredSpaceChanged: refreshDetails()
    Loader {
        id: details
        objectName: "spaceDetails"
        active: false
        y: rail.height + 6
        x: Math.max(0, Math.min(rail.width - width, rail.horizontalPadding +
            (rail.hoveredSpace - rail.first + 0.5) * rail.pitch - width / 2))
        sourceComponent: Rectangle {
            width: icons.implicitWidth + 20; height: icons.implicitHeight + 18
            color: rail.paletteData.bg
            radius: 12
            border.color: rail.paletteData.line
            Grid {
                id: icons
                x: 10; y: 9; spacing: 8
                columns: Math.max(1, Math.floor((rail.width - 12) / 26))
                Repeater {
                    model: rail.hoveredApps
                    WorkspaceAppMarker {
                        required property int index
                        required property var modelData
                        tag: "Detail" + index
                        icon: modelData.icon || ""
                        fallbackColor: rail.paletteData.soft
                        width: 18; height: 18
                        Accessible.name: modelData.name
                    }
                }
            }
        }
    }

    Rectangle {
        id: highlight
        objectName: "workspaceHighlight"
        property real slot: rail.activeSlot
        x: rail.horizontalPadding + slot * rail.pitch - rail.offset + (rail.pitch - width) / 2
        y: rail.below ? 29 : (rail.height - height) / 2
        width: rail.style === "dot" ? 4 : rail.style === "line" ? 14 : rail.pitch - 2
        height: rail.style === "dot" ? 4 : rail.style === "line" ? 3 : 24
        radius: rail.style === "frame" ? 6 : height / 2
        color: rail.below ? rail.tint
            : Qt.alpha(rail.tint, rail.style === "pill" ? 0.54 : 0.22)
        border.color: rail.tint
        border.width: rail.style === "frame" ? 1 : 0
        visible: rail.activeSlot >= 0 && rail.activeSlot < rail.rest.count
        Behavior on slot {
            enabled: rail.workspaceTime > 0 && !rail.folding
            NumberAnimation {
                duration: rail.workspaceTime
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.glide
            }
        }
    }

    Item {
        id: strip
        objectName: "workspaceStrip"
        x: rail.horizontalPadding
        width: rail.stripWidth
        height: parent.height
        clip: true
        Repeater {
            model: rail.rest.count
            Item {
                id: space
                required property int index
                readonly property int number: rail.first + index
                readonly property bool active: rail.current === number
                readonly property var app: rail.apps[number]
                readonly property bool showIcon: !!app && rail.options.workspaceIcons !== false
                objectName: "space" + number
                x: index * rail.pitch - rail.offset
                width: rail.pitch
                height: rail.height
                opacity: Motion.fade(Math.min(x + width, strip.width - x) / width, 0.25, 1)
                visible: opacity > 0
                enabled: opacity > 0.5
                Accessible.role: Accessible.Button
                Accessible.name: qsTr("Workspace %1").arg(number) + (app?.name ? ", " + app.name : "")
                Accessible.selected: active
                Accessible.onPressAction: rail.workspace(number)

                Rectangle {
                    x: (space.width - width) / 2
                    y: (space.height - height) / 2
                    width: space.width - 3
                    height: 23; radius: 6
                    color: rail.paletteData.line
                    opacity: hit.containsMouse && !space.active ? 0.5 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: rail.transition } }
                }
                Rectangle {
                    objectName: "spaceDot" + space.number
                    x: (space.width - width) / 2
                    y: (space.height - height) / 2
                    width: space.app ? 8 : 5
                    height: width; radius: width / 2
                    color: space.active ? rail.paletteData.fg : space.app ? rail.paletteData.peach : rail.paletteData.muted
                    visible: !space.showIcon
                }
                WorkspaceAppMarker {
                    tag: String(space.number)
                    icon: space.showIcon ? space.app.icon || "" : ""
                    fallbackColor: rail.paletteData.soft
                    visible: space.showIcon
                    x: (space.width - width) / 2
                    y: (space.height - height) / 2
                    scale: (rail.pitch + 9) / 32
                }
                Rectangle {
                    visible: space.showIcon && (space.app?.apps?.length || 0) > 1
                    anchors { right: parent.right; rightMargin: 2 }
                    y: 7; width: 5; height: 5; radius: 3
                    color: rail.paletteData.fg
                    border.width: 1; border.color: rail.paletteData.bg
                }
                NotchHit {
                    id: hit
                    onEntered: rail.hoveredSpace = space.number
                    onExited: if (rail.hoveredSpace === space.number) rail.hoveredSpace = 0
                    onClicked: rail.workspace(space.number)
                    onWheel: ev => rail.scroll(ev.angleDelta.y)
                }
            }
        }
    }

    Item {
        id: caption
        x: strip.x + strip.width + rail.horizontalPadding
        width: rail.captionWidth
        height: rail.height
        opacity: Motion.fade(width, 28, 58)
        visible: opacity > 0
        clip: true

        Rectangle {
            x: 0
            y: (caption.height - height) / 2
            width: 1; height: 14
            color: rail.paletteData.line
        }
        NotchLabel {
            objectName: "focusedApplication"
            paletteData: rail.paletteData
            x: 9
            width: Math.max(0, caption.width - x - rail.horizontalPadding)
            height: caption.height
            text: rail.appName
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: event => rail.scroll(event.angleDelta.y)
        }
    }
}
