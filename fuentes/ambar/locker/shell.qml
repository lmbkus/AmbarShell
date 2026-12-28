import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Io
import "../ui/WidgetCatalog.js" as Catalog
import "../ui" as UI
import "../ui/Motion.js" as Motion

ShellRoot {
    id: root
    readonly property var prefs: JSON.parse(Quickshell.env("AMBAR_FACE") || "{}")
    readonly property string base: Quickshell.env("AMBAR_BASE")
    property var glance: ({})
    property var levels: []
    readonly property var player: (prefs.lockMedia || prefs.lockCava) ?
        (Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null) : null
    property real elapsed: 0
    Timer {
        running: session.secure && !!root.prefs.lockMedia && !!root.player
        repeat: true; triggeredOnStart: true; interval: 1000
        onTriggered: root.elapsed = root.player?.position || 0
    }
    Process {
        id: rest
        command: ["quickshell","-p",root.base+"ui/shell.qml","ipc","call","ambar","resting","true"]
        running: session.secure && !root.approved
    }
    Process {
        id: meter
        command: ["flock","-w","1","-F",root.base+".audio-meter","cava","-p",root.base+"preset/cava-widgets.conf"]
        running: session.secure && !!root.prefs.lockCava && !!root.player?.isPlaying && !root.approved
        stdout: SplitParser {
            onRead: line => {
                const frame = Catalog.spectrum(line);
                if (frame) root.levels = frame;
            }
        }
        onExited: root.levels = []
    }
    Timer {
        running: session.secure && !root.approved
        interval: 15000; repeat: true; triggeredOnStart: true
        onTriggered: if (!details.running) details.running = true
    }
    Process {
        id: details
        command: ["python3",root.base+"ambient.py","lock"]
        stdout: SplitParser {
            onRead: line => {
                try { root.glance = JSON.parse(line); } catch (error) { root.glance = {}; }
            }
        }
    }
    property var pending: null
    property bool approved: false
    property bool failed: false
    property bool challenge: false
    signal resetFields()
    Component.onCompleted: {
        Quickshell.watchFiles = false;
        session.locked = true;
    }
    function answer() {
        if (!auth.responseRequired || !pending || !session.secure) return;
        const input = pending;
        pending = null;
        challenge = false;
        auth.respond(input.text);
        resetFields();
    }
    function attempt(input) {
        if (!session.secure || approved || pending || !input.length) return;
        failed = false;
        pending = input;
        if (auth.active && auth.responseRequired) answer();
        else if (auth.active || !auth.start()) {
            pending = null;
            resetFields();
            failed = true;
        }
    }
    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
    PamContext {
        id: auth
        configDirectory: Quickshell.env("AMBAR_PAM_DIR") || "/etc/pam.d"
        config: "hyprlock"
        onPamMessage: {
            if (!responseRequired) return;
            if (root.pending) root.answer();
            else root.challenge = true;
        }
        onCompleted: result => {
            root.pending = null;
            root.resetFields();
            root.challenge = false;
            if (result === PamResult.Success && session.secure) {
                root.approved = true;
                finish.start();
            } else root.failed = true;
        }
    }
    Timer {
        id: finish
        interval: Math.max(1, Motion.lockDuration(root.prefs))
        onTriggered: {
            if (!root.approved) return;
            session.locked = false;
            leave.start();
        }
    }
    Timer { id: leave; interval: 120; onTriggered: Qt.quit() }
    Timer {
        interval: 4000
        running: true
        onTriggered: if (!session.secure && !root.approved) Qt.exit(2)
    }
    WlSessionLock {
        id: session
        WlSessionLockSurface {
            color: "#171519"
            UI.LockView {
                id: view
                anchors.fill: parent
                active: session.secure
                prefs: root.prefs
                now: clock.date
                glance: root.glance
                levels: root.levels
                track: root.prefs.lockMedia && root.player ? {
                    title: root.player.trackTitle || "", cover: root.player.trackArtUrl || "",
                    playing: root.player.isPlaying, length: root.player.length || 0, elapsed: root.elapsed
                } : ({})
                onPlayback: action => {
                    if (!session.secure || !root.player || !root.prefs.lockMedia || root.approved) return;
                    if (action === 0) root.player.previous();
                    if (action === 1) root.player.togglePlaying();
                    if (action === 2) root.player.next();
                }
                wallpaper: Quickshell.env("AMBAR_WALL")
                accent: prefs.tint || "#e6d6df"
                failed: root.failed
                challenge: root.challenge
                approved: root.approved
                busy: !!root.pending || (auth.active && !root.challenge)
                onSubmit: root.attempt(view.field)
                Connections {
                    target: root
                    function onResetFields() { view.clearEntry(); }
                }
            }
        }
    }
}
