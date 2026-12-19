import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

ShellRoot {
    id: root
    readonly property string base: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/ambar/"
    property var info: ({})
    property bool hidden: false
    property bool keepAwake: false
    property int sessionChoice: -1
    IdleInhibitor {
        window: panel
        enabled: root.keepAwake && !root.hidden
    }
    function toggleAwake() {
        keepAwake = !keepAwake;
        hidden = false;
        front.showOsd(keepAwake ? "Keep awake on" : "Keep awake off");
    }
    property bool inbox: false
    onInboxChanged: {
        if (inbox) {
            hidden = false;
            front.open(-1);
            update("inbox");
        }
    }
    property bool editing: false
    property string saveError: ""
    property var pendingSave: ({})
    property var saved: info.preferences || ({})
    readonly property var preferences: editing && editor.item ? editor.item.draft : saved
    readonly property var preview: editing && editor.item ? Object.assign({}, info, { theme: editor.item.base }) : info
    function settings() {
        sessionChoice = -1;
        inbox = false;
        if (writer.running)
            return;
        if (editing) {
            editing = false;
            return;
        }
        if (!info.defaults) {
            update("init");
            return;
        }
        front.open(-1);
        saveError = "";
        editing = true;
    }
    Process {
        id: writer
        onExited: (code, status) => {
            if (code === 0 && status === 0) {
                if (root.pendingSave.palette !== root.saved.palette) {
                    root.info = Object.assign({}, root.info, { theme: editor.item.base });
                    root.update("reset");
                }
                root.saved = root.pendingSave;
                root.editing = false;
            } else {
                root.saveError = "Could not save. Check your state folder.";
            }
        }
    }
    property var players: Mpris.players.values
    property var player: players.find(p => p.isPlaying) || players[0] || null
    property var layouts: ({})
    readonly property string activeLayout: Hyprland.focusedWorkspace?.lastIpcObject?.tiledLayout || ""
    function displayLayout(workspace) {
        const name = activeLayout || layouts[workspace] || "master";
        return name.charAt(0).toUpperCase() + name.slice(1);
    }
    property real trackTime: 0
    property string pending: ""
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sound: sink?.audio || null
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
    function update(kind = "tick") {
        if (!status.running) {
            status.running = true;
            return;
        }
        if (kind === "volume" && sound) {
            front.showOsd("Volume   " + front.vol);
            return;
        }
        status.write(kind + (sound ? " native" : "") + "\n");
    }
    onHiddenChanged: {
        if (!hidden)
            update();
    }
    function run(action, arg) {
        let argv = ["python3", base + "control.py", action];
        if (arg)
            argv.push(arg);
        Quickshell.execDetached(argv);
    }
    function music(action, val) {
        if (!player)
            return;
        if (action === "play")
            player.togglePlaying();
        if (action === "prev")
            player.previous();
        if (action === "next")
            player.next();
        if (action === "seek" && player.canSeek)
            player.position = val;
    }
    SystemClock {
        id: clock
        precision: root.preferences.seconds || root.info.recording > 0 || root.info.voice > 0 ? SystemClock.Seconds : SystemClock.Minutes
    }
    Timer {
        interval: root.inbox ? 3000 : (front.page === 3 || front.page === 0 ? 4000 : (root.preferences.poll || 8) * 1000)
        repeat: true
        running: !root.hidden
        onTriggered: {
            if (!front.inMotion && !tray.inMotion)
                root.update(root.info.theme ? (root.inbox ? "inbox" : "tick") : "init");
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: !!root.player && front.page === 1
        triggeredOnStart: true
        onTriggered: root.trackTime = root.player?.position || 0
    }
    Timer {
        id: delay
        interval: 75
        onTriggered: {
            root.update(root.pending);
            root.pending = "";
        }
    }
    Process {
        id: status
        command: ["python3", root.base + "status.py", "--stream"]
        stdinEnabled: true
        Component.onCompleted: running = true
        onStarted: root.update("init")
        stdout: SplitParser {
            onRead: line => {
                try {
                    const [kind, fields] = JSON.parse(line);
                    if (kind === "inbox" && !root.inbox) {
                        root.update("forget");
                        return;
                    }
                    if (Object.keys(fields).length > 0)
                        root.info = Object.assign({}, root.info, fields);
                    if (fields.voice || fields.recording) root.hidden = false;
                    if (kind === "light")
                        front.showOsd("Brightness   " + front.percent(root.info.light));
                    if (kind === "volume")
                        front.showOsd("Volume   " + front.vol);
                } catch (e) {
                    console.warn("Status unavailable", e);
                }
            }
        }
    }
    Timer {
        id: stopScan
        interval: 380
        onTriggered: {
            if (front.page !== 2 && gallery.running)
                gallery.running = false;
        }
    }
    Timer {
        id: publishTimer
        interval: 140
        onTriggered: gallery.publish()
    }
    Process {
        id: gallery
        property var batch: []
        property int highlight: -1
        function publish() {
            publishTimer.stop();
            if (!batch.length)
                return;
            if (front.inMotion && front.cards.length)
                return;
            front.cards = front.cards.concat(batch);
            if (highlight >= 0 && !front.query)
                front.selected = highlight;
            batch = [];
            highlight = -1;
        }
        command: ["python3", root.base + "theme.py"]
        onExited: publish()
        stdout: SplitParser {
            onRead: line => {
                try {
                    const pic = JSON.parse(line);
                    if (pic.path === root.info.path)
                        gallery.highlight = front.cards.length + gallery.batch.length;
                    gallery.batch.push(pic);
                    if (gallery.batch.length >= (front.cards.length ? 64 : 3) && (!front.inMotion || !front.cards.length))
                        gallery.publish();
                    else if (!publishTimer.running)
                        publishTimer.start();
                } catch (e) {
                    console.warn("Image unavailable", e);
                }
            }
        }
    }
    IpcHandler {
        target: "ambar"
        function awake(): void { root.toggleAwake() }
        function session(choice: int): void {
            if (writer.running || !root.info.theme) return;
            root.editing = false;
            root.inbox = false;
            front.open(-1);
            root.sessionChoice = root.sessionChoice >= 0 ? -1 : (choice === 1 ? 1 : 0);
        }
        function settings(): void {
            root.settings();
        }
        function toggle(page: int): void {
            if (writer.running)
                return;
            root.editing = false;
            root.sessionChoice = -1;
            if (page === 4 || (page === 5 && root.inbox)) {
                root.inbox = !root.inbox;
                return;
            }
            root.inbox = false;
            root.hidden = false;
            front.toggle(page);
        }
        function bar(): void {
            if (writer.running)
                return;
            root.editing = false;
            front.open(-1);
            root.inbox = false;
            root.hidden = !root.hidden;
            if (root.hidden) root.keepAwake = false;
        }
        function refresh(kind: string): void {
            if (kind === "status") {
                root.update(root.inbox ? "inbox" : front.page === 3 ? "system" : "tick");
                return;
            }
            root.pending = kind;
            delay.restart();
        }
        function layout(ws: int, label: string): void {
            let next = Object.assign({}, root.layouts);
            next[ws] = label;
            root.layouts = next;
            Hyprland.refreshWorkspaces();
        }
        function wallpaper(): void {
            root.update("reset");
        }
        function reset(): void {
            root.layouts = ({});
            Hyprland.refreshWorkspaces();
            root.update("reset");
        }
    }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }
            color: root.info.theme?.bg || "#191615"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "ambar-wall"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            Wallpaper {
                anchors.fill: parent
                requested: root.info.wall || ""
                accent: front.p.amber
                sweepTime: root.preferences.wallMotion ?? 780
                hold: front.opening && !front.expanded && !root.hidden
            }
        }
    }
    PanelWindow {
        id: panel
        anchors {
            left: true
            top: true
            right: true
        }
        implicitHeight: 376
        mask: Region {
            width: panel.width
            height: front.expanded ? panel.height : 46
        }
        HyprlandFocusGrab {
            windows: [panel]
            active: front.expanded && panel.visible
            onCleared: {
                if (front.expanded)
                    front.open(-1);
            }
        }
        visible: !root.hidden
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 46
        color: "transparent"
        WlrLayershell.namespace: "ambar"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: front.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        Surface {
            id: front
            anchors.fill: parent
            stats: root.preview
            prefs: root.preferences
            awake: root.keepAwake
            onSettingsRequested: root.settings()
            onDrawerRequested: root.inbox = !root.inbox
            onInMotionChanged: if (!inMotion)
                gallery.publish()
            volume: root.sound ? Math.round(root.sound.volume * 100) : (root.info.volume ?? -1)
            muted: root.sound ? root.sound.muted : !!root.info.muted
            activeBar: !root.hidden
            onPageChanged: {
                if (page !== 2 && gallery.running)
                    stopScan.restart();
                if (page === 0)
                    root.update("overview");
                if (page === 3)
                    root.update("system");
                if (page >= 0)
                    root.inbox = false;
            }
            current: Hyprland.focusedWorkspace?.id || 1
            busy: Hyprland.workspaces.values.filter(q => q.toplevels.values.length > 0).map(q => q.id)
            layoutName: root.displayLayout(current)
            now: clock.date
            song: root.player?.trackTitle || ""
            artist: root.player?.trackArtist || ""
            cover: root.player?.trackArtUrl || ""
            playing: root.player?.isPlaying || false
            duration: Math.max(0, root.player?.length || 0)
            position: Math.max(0, root.trackTime)
            onInvoke: (name, arg) => root.run(name, arg)
            onWorkspace: number => Hyprland.dispatch("hl.dsp.focus({workspace=" + number + "})")
            onMedia: (action, value) => root.music(action, value)
            onScan: {
                if (!gallery.running) {
                    cards = [];
                    gallery.batch = [];
                    gallery.highlight = -1;
                    gallery.running = true;
                }
            }
        }
    }
    PanelWindow {
        id: drawerWindow
        screen: panel.screen
        anchors {
            top: true
            bottom: true
            right: true
        }
        margins {
            top: 52
            bottom: 11
        }
        implicitWidth: 338
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: tray.shown
        WlrLayershell.namespace: "ambar-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.inbox ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        HyprlandFocusGrab {
            windows: [drawerWindow]
            active: root.inbox && drawerWindow.visible
            onCleared: root.inbox = false
        }
        Drawer {
            id: tray
            anchors.fill: parent
            p: front.p
            stats: root.info
            active: root.inbox
            speed: root.preferences.drawerSpeed ?? 320
            startMode: root.preferences.drawerFilter ?? 0
            showBody: root.preferences.preview ?? true
            onShownChanged: if (!shown && root.info.notices)
                root.update("forget")
            onClose: root.inbox = false
            onInvoke: (name, arg) => root.run(name, arg)
        }
    }
    PanelWindow {
        id: options
        screen: panel.screen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        visible: root.editing
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "ambar-settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Loader {
            id: editor
            active: root.editing
            anchors.fill: parent
            focus: true
            sourceComponent: Settings {
                original: root.saved
                defaults: root.info.defaults || ({})
                stats: root.info
                timeLabel: front.clockText
                errorText: root.saveError
                saving: writer.running
                onCancel: root.editing = false
                onCommit: values => {
                    root.pendingSave = values;
                    root.saveError = "";
                    writer.command = ["python3", root.base + "preferences.py", JSON.stringify(values)];
                    writer.running = true;
                }
            }
        }
    }
    PanelWindow {
        screen: panel.screen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        visible: root.sessionChoice >= 0
        color: "transparent"
        WlrLayershell.namespace: "ambar-session"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        Loader {
            anchors.fill: parent
            active: root.sessionChoice >= 0
            focus: true
            sourceComponent: Session {
                paletteData: front.p
                hour12: root.preferences.hour12 ?? false
                backdrop: root.info.wall || ""
                now: clock.date
                choice: Math.max(0,root.sessionChoice)
                motion: front.motionTime
                capturing: front.capturing
                onCancel: root.sessionChoice = -1
                onExecute: action => {
                    root.sessionChoice = -1;
                    root.keepAwake = false;
                    root.run("session-confirm", action);
                }
            }
        }
    }
}
