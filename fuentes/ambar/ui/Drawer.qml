pragma ComponentBehavior: Bound
import "Motion.js" as Motion
import "AmbarInk.js" as Ink
import QtQuick
import QtQuick.Controls.Basic as Controls

FocusScope {
    id: drawer
    property var p: Ink.material({})
    property var stats: ({})
    property string link: "offline"
    property string address: ""
    property bool quiet: false
    property bool recording: false
    property var noticeIcon: name => ""
    readonly property color muted: p.dim
    readonly property color surface: p.panel
    readonly property color highlight: p.hover
    property var plugins: ({})
    property var pluginIcon: name => ""
    readonly property var activePlugins: Object.keys(plugins).filter(id => plugins[id]?.enabled)
    signal launchPlugin(string id)
    property bool active: false
    property var omitted: []
    readonly property var items: {
        const rows = stats.notices || [];
        if (!omitted.length && !hiddenHistory.length) return rows;
        const hidden = new Set(hiddenHistory);
        const removed = new Set(omitted);
        return rows.filter(n => !removed.has(n.id) && (n.live || !hidden.has(n.id)));
    }
    property var hiddenHistory: []
    function dismiss(n) {
        if (n.live) {
            omitted = omitted.concat([n.id]);
            invoke("dismiss-note", String(n.id));
        } else hiddenHistory = hiddenHistory.concat([n.id]).slice(-64);
    }
    function clearNow() {
        if (!clearButton.enabled) return;
        omitted = (stats.notices || []).map(n => n.id);
        hiddenHistory = [];
        invoke("clear-notices", "");
    }
    Timer { id: retry; interval: 4500; onTriggered: drawer.omitted = [] }
    onOmittedChanged: if (omitted.length) retry.restart()
    property int speed: 360
    property string effect: "slide"
    onSpeedChanged: if (!speed) { slide.stop(); progress = active ? 1 : 0; }
    readonly property bool shown: active || progress > 0
    property real progress: 0
    readonly property bool inMotion: slide.running
    property color titleColor: p.amber
    property bool showBody: true
    signal close
    signal invoke(string name, string arg)
    clip: true
    enabled: active
    onActiveChanged: {
        if (active) forceActiveFocus();
        Motion.retarget(slide, progress, active ? 1 : 0, speed * (active ? 1 : 0.78));
    }
    Keys.onEscapePressed: close()
    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Delete) {
            if (!e.isAutoRepeat && clearButton.enabled) drawer.clearNow();
            e.accepted = true;
        }
    }
    NumberAnimation {
        id: slide
        objectName: "drawerSlide"
        target: drawer
        property: "progress"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.glide
    }
    component T: Text {
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: drawer.p.fg
        verticalAlignment: Text.AlignVCenter
    }
    component Action: Rectangle {
        id: action
        required property string label
        required property string symbol
        property bool selected: false
        property color accent: drawer.p.amber
        property bool flat: false
        property int iconSize: 19
        readonly property color ink: selected ? Ink.mix(accent, drawer.p.fg, 0.24)
            : flat && !hit.containsMouse ? drawer.muted : drawer.p.fg
        signal pressed()
        width: 34
        height: 34
        radius: 10
        color: selected ? Qt.tint(drawer.p.panel, Qt.alpha(accent, hit.containsMouse ? 0.26 : 0.16))
            : hit.containsMouse ? drawer.highlight : flat ? "transparent" : drawer.p.control
        border.width: activeFocus || selected || !flat ? 1 : 0
        border.color: activeFocus ? drawer.p.focus : selected ? Qt.alpha(accent, 0.46) : Qt.alpha(drawer.p.line, 0.68)
        opacity: hit.pressed ? 0.75 : 1
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: pressed()
        Keys.onSpacePressed: event => { if (!event.isAutoRepeat) pressed(); }
        Keys.onReturnPressed: event => { if (!event.isAutoRepeat) pressed(); }
        Keys.onEnterPressed: event => { if (!event.isAutoRepeat) pressed(); }
        Controls.ToolTip.visible: hit.containsMouse && drawer.active
        Controls.ToolTip.delay: 500
        Controls.ToolTip.text: label
        Emblem {
            anchors.centerIn: parent
            symbol: action.symbol
            color: action.ink
            font.pixelSize: action.iconSize
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.pressed()
        }
    }
    AmbarPanel {
        id: body
        objectName: "drawerBody"
        p: drawer.p
        transform: Translate {
            x: (1 - drawer.progress) * (drawer.effect === "slide" ? drawer.width : drawer.effect === "glide" ? 56 : 0)
            y: drawer.effect === "rise" ? 18 * (1 - drawer.progress) : 0
        }
        opacity: drawer.effect === "slide" ? 1 : drawer.progress
        width: drawer.width
        height: drawer.height
        readonly property real inset: Math.min(16, width * 0.045)
        readonly property bool compact: height < 440
        AmbarPanelHeader {
            id: heading
            x: body.inset; y: body.inset
            width: parent.width - 2 * x
            height: body.height < 416 ? 38 : implicitHeight
            p: drawer.p
            motion: drawer.speed
            glyph: drawer.quiet ? "bell-off" : "bell"
            title: qsTr("Notifications")
            detail: feed.count === 1 ? qsTr("1 notification")
                : feed.count > 1 ? qsTr("%1 notifications").arg(feed.count)
                : drawer.quiet ? qsTr("Do not disturb") : ""
            onDismiss: drawer.close()
        }
        ListView {
            id: messages
            objectName: "notificationList"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: body.inset
            anchors.rightMargin: body.inset
            anchors.top: heading.bottom
            anchors.topMargin: 10
            anchors.bottom: clearButton.top
            anchors.bottomMargin: 6
            clip: true
            spacing: 6
            cacheBuffer: 80
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            model: ListModel { id: feed }
            function fields(n) {
                return {uid: String(n.id), application: n.app || "Desktop", summary: n.title || "",
                    message: n.body || "", live: !!n.live, urgent: !!n.urgent, actionable: !!n.actionable};
            }
            function sync() {
                const rows = drawer.items;
                if (!rows.length) {
                    if (feed.count) feed.clear();
                    return;
                }
                let start = 0;
                while (start < rows.length && start < feed.count && feed.get(start).uid === String(rows[start].id))
                    ++start;
                let oldEnd = feed.count, end = rows.length;
                while (oldEnd > start && end > start && feed.get(oldEnd-1).uid === String(rows[end-1].id)) {
                    --oldEnd;
                    --end;
                }
                if (oldEnd > start) feed.remove(start,oldEnd-start);
                for (let i = 0; i < rows.length; ++i) {
                    const n = rows[i];
                    if (i >= start && i < end) {
                        feed.insert(i,fields(n));
                        continue;
                    }
                    const old = feed.get(i);
                    if (old.application !== n.app || old.summary !== n.title || old.message !== n.body ||
                            old.live !== !!n.live || old.urgent !== !!n.urgent || old.actionable !== !!n.actionable)
                        feed.set(i,fields(n));
                }
                if (!start && end > 0 && messages.atYBeginning) messages.positionViewAtBeginning();
            }
            Connections { target: drawer; function onItemsChanged() { messages.sync(); } }
            Component.onCompleted: sync()
            displaced: Transition {
                enabled: drawer.speed > 0 && drawer.active && !drawer.inMotion
                NumberAnimation { property: "y"; duration: Math.min(drawer.speed,145); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
            }
            delegate: Rectangle {
                id: note
                required property var model
                width: messages.width
                height: Math.max(52, copy.height + 23)
                radius: 13
                color: area.containsMouse || activeFocus ? drawer.highlight : drawer.surface
                border.color: activeFocus ? drawer.p.focus
                    : Qt.alpha(model.urgent ? drawer.p.coral : drawer.p.line, 0.6)
                readonly property color tint: model.urgent ? drawer.p.coral : model.live ? drawer.titleColor : drawer.muted
                readonly property string iconName: (model.application ?? "").toLowerCase().replace(/ +/g, "-")
                readonly property bool interactive: !!model.live && !!model.actionable
                activeFocusOnTab: interactive
                Accessible.role: interactive ? Accessible.Button : Accessible.StaticText
                Accessible.name: model.application + ", " + model.summary
                Accessible.onPressAction: openNotice()
                Keys.onReturnPressed: openNotice()
                Keys.onSpacePressed: openNotice()
                function openNotice() {
                    if (!interactive) return;
                    drawer.invoke("open-note", model.uid);
                    drawer.close();
                }
                Rectangle {
                    id: appTile
                    x: 10; y: 11; width: 30; height: 30; radius: 9
                    color: Ink.mix(drawer.surface, note.tint, 0.13)
                    Image {
                        id: appIcon
                        anchors.centerIn: parent
                        width: 17; height: 17
                        sourceSize: Qt.size(width, height)
                        source: /^[a-z0-9][a-z0-9_.-]{0,95}$/.test(note.iconName) ? drawer.noticeIcon(note.iconName) : ""
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Emblem {
                        anchors.centerIn: parent
                        visible: appIcon.status !== Image.Ready
                        symbol: "bell"
                        color: note.tint
                        font.pixelSize: 17
                    }
                }
                Column {
                    id: copy
                    x: appTile.x + appTile.width + 9
                    y: 11
                    width: Math.max(0, parent.width - x - 12)
                    spacing: 3
                    T {
                        width: Math.max(0, parent.width - 28)
                        color: note.tint
                        font.pixelSize: 12
                        text: note.model.application ?? ""
                    }
                    T {
                        width: Math.max(0, parent.width - 28)
                        text: note.model.summary ?? ""
                        font.pixelSize: 14
                    }
                    T {
                        width: parent.width
                        visible: !!note.model.message && drawer.showBody
                        text: drawer.showBody ? (note.model.message ?? "") : ""
                        font.weight: Font.Normal
                        font.pixelSize: 13
                        color: drawer.muted
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.rightMargin: 37
                    hoverEnabled: true
                    enabled: note.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: note.openNotice()
                }
                Action {
                    objectName: "removeAlert" + note.model.uid
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    y: 4
                    flat: true
                    label: "Dismiss notification"
                    symbol: "x"
                    iconSize: 14
                    onPressed: drawer.dismiss({id: Number(note.model.uid), live: note.model.live})
                }
            }
        }
        Column {
            anchors.centerIn: messages
            visible: feed.count === 0 && (!!drawer.stats.notices || !!drawer.stats.noticeError)
            spacing: 10
            Rectangle {
                visible: messages.height > 106
                anchors.horizontalCenter: parent.horizontalCenter
                width: 54; height: 54; radius: 16
                color: drawer.p.selected
                border.color: Qt.alpha(drawer.p.focus, 0.23)
                Emblem {
                    anchors.centerIn: parent
                    symbol: drawer.quiet ? "bell-off" : "bell"
                    color: drawer.p.focus
                    font.pixelSize: 24
                }
            }
            T {
                color: drawer.muted
                font.weight: Font.Normal
                font.pixelSize: 14
                text: drawer.stats.noticeError ? "Mako is unavailable" : "No notifications"
            }
        }
        Action {
            id: clearButton
            objectName: "clearInbox"
            width: 40
            height: visible ? 40 : 0
            anchors.right: messages.right
            anchors.bottom: footer.top
            anchors.bottomMargin: visible ? 8 : 0
            label: qsTr("Clear notifications")
            symbol: "trash-2"
            visible: !drawer.stats.noticeError && feed.count > 0
            enabled: visible
            onPressed: drawer.clearNow()
        }
        Rectangle {
            id: footer
            anchors.left: messages.left
            anchors.right: messages.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: body.inset
            height: quickControls.implicitHeight + 20
            color: drawer.p.panel
            border.color: Qt.alpha(drawer.p.line, 0.65)
            radius: 15
            Column {
                id: quickControls
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8
                ListView {
                    id: pluginsRow
                    width: parent.width
                    height: 38
                    visible: count > 0
                    orientation: ListView.Horizontal
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    spacing: 8
                    model: drawer.activePlugins
                    delegate: Rectangle {
                        id: pluginItem
                        required property string modelData
                        readonly property var plugin: drawer.plugins[modelData] || ({})
                        objectName: "plugin-" + modelData
                        width: Math.min(pluginsRow.width, 156, pluginTitle.implicitWidth + 49)
                        height: pluginsRow.height
                        color: pluginHit.containsMouse || activeFocus ? drawer.highlight : drawer.surface
                        radius: 12
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: pluginTitle.text
                        Accessible.onPressAction: drawer.launchPlugin(modelData)
                        Keys.onReturnPressed: drawer.launchPlugin(modelData)
                        Keys.onSpacePressed: drawer.launchPlugin(modelData)
                        Image {
                            id: pluginImage
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            source: drawer.pluginIcon(pluginItem.plugin.icon || "application-x-executable")
                            width: 18
                            height: 18
                            sourceSize: Qt.size(width, height)
                            fillMode: Image.PreserveAspectFit
                        }
                        Emblem {
                            anchors.centerIn: pluginImage
                            visible: pluginImage.status !== Image.Ready
                            symbol: "plug"
                            color: drawer.p.fg
                            font.pixelSize: 17
                        }
                        T {
                            id: pluginTitle
                            x: 36
                            width: Math.max(0, parent.width - x - 10)
                            anchors.verticalCenter: parent.verticalCenter
                            text: pluginItem.plugin.label?.trim() || pluginItem.plugin.name || pluginItem.modelData
                        }
                        MouseArea {
                            id: pluginHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: drawer.launchPlugin(pluginItem.modelData)
                        }
                    }
                }
                T {
                    x: 3
                    text: qsTr("Quick actions")
                    color: drawer.p.soft
                    font.pixelSize: 12
                    visible: !body.compact
                }
                Row {
                    id: actions
                    width: parent.width
                    spacing: 7
                    component Toggle: Action {
                        width: (actions.width - 4 * actions.spacing) / 5
                        height: body.compact ? 36 : 40
                        radius: 11
                    }
                    Toggle {
                        objectName: "quickNetwork"
                        symbol: drawer.link === "offline" ? "wifi-off" : "wifi"
                        label: (drawer.link === "lan" ? "Wi-Fi and Ethernet" : "Wi-Fi") + (drawer.address ? " · " + drawer.address : "")
                        selected: drawer.link === "wifi" || drawer.link === "lan"
                        onPressed: drawer.invoke("network", "")
                    }
                    Toggle {
                        objectName: "quickQuiet"
                        symbol: drawer.quiet ? "bell-off" : "bell"
                        label: drawer.quiet ? "Allow notifications" : "Do not disturb"
                        selected: drawer.quiet
                        onPressed: drawer.invoke("quiet", "")
                    }
                    Toggle {
                        objectName: "quickRecord"
                        symbol: drawer.recording ? "square" : "circle-dot"
                        label: drawer.recording ? "Stop and save recording" : "Record screen"
                        selected: drawer.recording
                        accent: drawer.p.coral
                        onPressed: drawer.recording ? drawer.invoke("record-stop", "") : drawer.invoke("record", "screen-audio")
                    }
                    Toggle {
                        objectName: "quickOutput"
                        symbol: "volume-2"
                        label: "Audio output"
                        onPressed: drawer.invoke("audio-output", "")
                    }
                    Toggle {
                        objectName: "quickSettings"
                        symbol: "settings"
                        label: "Ambar settings"
                        onPressed: drawer.invoke("settings", "")
                    }
                }
            }
        }
    }
}
