import QtQuick
import "WidgetCatalog.js" as Catalog
import "Motion.js" as Motion
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

ShellRoot {
    id: root
    AmbarFonts {}

    readonly property string base: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/ambar/"
    property var info: ({})
    property bool desktopReady: false
    property bool resting: false
    onRestingChanged: {
        if (resting) {
            if (front.launcher || front.headerMenu) front.open(-1);
        } else if (weatherCity !== "Off") weatherDelay.restart();
    }
    property string forecast: ""
    readonly property string weatherCity: preferences.weatherCity || "Off"
    onWeatherCityChanged: {
        forecast = "";
        weatherDelay.stop();
        if (weatherCity !== "Off") weatherDelay.restart();
    }
    Timer {
        id: weatherDelay; interval: 600
        onTriggered: {
            if (root.weatherCity === "Off" || root.resting) return;
            if (weather.running) { restart(); return; }
            weather.command = ["python3",root.base+"ambient.py","weather",root.weatherCity];
            weather.running = true;
        }
    }
    Timer {
        running: root.weatherCity !== "Off" && !root.resting; interval: 1800000; repeat: true
        onTriggered: weatherDelay.restart()
    }
    Process {
        id: weather
        onExited: (code,status) => {
            if ((code !== 0 || status !== 0) && root.weatherCity !== "Off" && !root.forecast)
                root.forecast = "Unavailable";
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const data = JSON.parse(line);
                    if (data.city === root.weatherCity) root.forecast = data.weather || "Unavailable";
                    else weatherDelay.restart();
                } catch (error) { root.forecast = ""; }
            }
        }
    }
    property bool hidden: false
    property int edge: 0
    readonly property bool edgesAllowed: !hidden && !arranging && !editing && !inbox && !front.expanded && !front.headerMenu
    onEdgesAllowedChanged: if (!edgesAllowed) edge = 0
    DeskBridge { id: tools; base: root.base }
    property bool inbox: false
    onInboxChanged: {
        if (inbox) {
            hidden = false;
            front.open(-1);
            update("inbox");
        }
    }
    Process {
        id: places
        property int session: 0
        property bool answered: false
        stdout: SplitParser {
            onRead: line => {
                places.answered = true;
                if (!root.settingsPage || places.session !== root.settingsSession) return;
                try { root.settingsPage.locationResults(JSON.parse(line)); }
                catch (e) { root.settingsPage.locationResults({error:"Could not read location results."}); }
            }
        }
        onExited: (code,status) => {
            if (!answered && root.settingsPage && session === root.settingsSession)
                root.settingsPage.locationResults({error:"Location search unavailable. Try again."});
        }
    }
    property int settingsSession: 0
    AppSource { id: appSource }
    Timer {
        id: refreshClients
        interval: 120
        triggeredOnStart: false
        running: true
        onTriggered: Hyprland.refreshToplevels()
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "movewindowv2")
                refreshClients.restart();
        }
    }
    Timer {
        interval: 550
        running: !!root.info.theme && !root.resting && !root.hidden && !front.inMotion && !appSource.active
        onTriggered: appSource.active = true
    }
    function launchDesktopEntry(entry) {
        if (!entry) return false;
        try {
            if (entry.runInTerminal && entry.command.length) {
                const argv = ["kitty"];
                if (entry.workingDirectory) argv.push("--directory", entry.workingDirectory);
                Quickshell.execDetached(argv.concat(["--"], Array.from(entry.command)));
            } else entry.execute();
            return true;
        } catch (error) {
            console.warn("Could not start", entry.name, error);
            return false;
        }
    }
    function launchPlugin(id) {
        const plugin = saved.plugins?.[id];
        if (!plugin?.enabled) return;
        const desktopId = plugin.desktopId;
        const entry = DesktopEntries.byId(desktopId.slice(0, -8)) || DesktopEntries.byId(desktopId);
        inbox = false;
        if (!launchDesktopEntry(entry)) front.showOsd("Could not start " + (plugin.label.trim() || plugin.name));
    }
    property bool heldDraft: false
    function leaveSettings() {
        if (!editing) return;
        heldDraft = !!settingsPage?.dirty;
        editing = false;
    }
    function switchApps() {
        if (resting || writer.running) return;
        leaveSettings();
        edge = 0;
        inbox = false;
        hidden = false;
        front.toggle(7);
    }
    property bool editing: false
    property string saveError: ""
    property var pendingSave: ({})
    readonly property var saved: info.preferences || ({})
    readonly property Settings settingsPage: editor.item as Settings
    readonly property var preferences: editing && settingsPage ? settingsPage.draft : saved
    readonly property var preview: editing && settingsPage ? Object.assign({}, info, { theme: settingsPage.base }) : info
    function toggleSettings(section = 0) {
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
        const page = settingsPage;
        if (page) {
            if (!heldDraft) {
                settingsSession++;
                places.running = false;
                page.discard();
            }
            if (!heldDraft || section !== 0) page.section = section;
            page.forceActiveFocus();
        }
        heldDraft = false;
    }
    Process {
        id: writer
        onExited: (code, status) => {
            if (code === 0 && status === 0) {
                if (root.pendingSave.palette !== root.saved.palette) {
                    root.info = Object.assign({}, root.info, { theme: root.settingsPage?.base || root.info.theme });
                    root.update("reset");
                }
                if (["tiling","gapInner","gapOuter","windows","spaces","corners","windowSpeed","border","blur","shadow","launcherMotion"]
                        .some(key => root.pendingSave[key] !== root.saved[key])) {
                    root.layouts = ({});
                    Hyprland.refreshWorkspaces();
                }
                root.info = Object.assign({}, root.info, { preferences: root.pendingSave });
                root.saveError = "";
            } else {
                root.saveError = "Could not save. Check your state folder.";
            }
        }
    }
    property var players: Mpris.players.values
    property var player: players.find(p => p.isPlaying) || players[0] || null
    property var layouts: ({})
    readonly property string activeLayout: Hyprland.focusedWorkspace?.lastIpcObject?.tiledLayout || ""
    function clearStaleLayouts() {
        let next = {};
        for (const ws of Hyprland.workspaces.values) {
            if (layouts[ws.id] && !ws.lastIpcObject?.tiledLayout) next[ws.id] = layouts[ws.id];
        }
        layouts = next;
    }
    Timer {
        id: updateLayout; interval: 420
        onTriggered: root.clearStaleLayouts()
    }
    function displayLayout(workspace) {
        const name = (layouts[workspace] || activeLayout || saved.tiling || "grid").toLowerCase();
        if (name === "lua:ambargrid" || name === "ambargrid") return "Grid";
        return name.charAt(0).toUpperCase() + name.slice(1);
    }
    property real trackTime: 0
    readonly property var metrics: Object.assign({},info,{
        weather: forecast, song: front.song, artist: front.artist, cover: front.cover, playing: front.playing,
        position: front.position, duration: front.duration, current: front.current,
        layoutName: front.layoutName, volume: front.volume, muted: front.muted
    })
    readonly property bool arranging: editing && !!settingsPage?.arranging
    readonly property bool meterTiles: !!(preferences.widgetLayout?.temp || preferences.widgetLayout?.cpu || preferences.widgetLayout?.system || preferences.widgetLayout?.disk)
    onMeterTilesChanged: if (meterTiles && status.running) update("tick")
    readonly property bool musicTile: !!preferences.widgetLayout?.music
    readonly property bool meterVisible: !!(preferences.widgetLayout?.cava || preferences.widgetLayout?.orbit)
    readonly property bool notchMeter: !hidden && front.showTrack
    readonly property bool wantsCava: !resting && (meterVisible || notchMeter)
    property var levels: []
    property bool cavaMissing: false
    property int retries: 0
    property bool pulseBackend: false
    property double frameAt: 0
    property string previousFrame: ""
    function startAnalyzer() {
        if (!wantsCava || retryMeter.running || cavaProcess.running) return;
        frameAt = Date.now();
        previousFrame = "";
        cavaProcess.running = true;
    }
    function restartAnalyzer(switchInput = false) {
        levels = [];
        if (!wantsCava) return;
        if (switchInput) pulseBackend = !pulseBackend;
        retryMeter.restart();
        if (cavaProcess.running) cavaProcess.running = false;
    }
    onSinkChanged: if (wantsCava && cavaProcess) restartAnalyzer()
    onWantsCavaChanged: {
        retryMeter.stop();
        levels = [];
        retries = 0;
        cavaMissing = false;
        if (wantsCava) Qt.callLater(startAnalyzer);
        else cavaProcess.running = false;
    }
    Timer {
        id: retryMeter
        interval: Math.min(6000, 260*Math.pow(2,root.retries))
        onTriggered: root.startAnalyzer()
    }
    Timer {
        interval: 1000; repeat: true; running: root.wantsCava
        onTriggered: {
            if (!cavaProcess.running) {
                if (!retryMeter.running) {
                    root.cavaMissing = true;
                    root.retries = Math.min(5,root.retries+1);
                    retryMeter.restart();
                }
                return;
            }
            const now = Date.now();
            if (now-root.frameAt > 2500) root.restartAnalyzer(true);
        }
    }
    Process {
        id: cavaProcess
        command: ["cava","-p",root.base+(root.pulseBackend ? "preset/cava-widgets.conf" : "preset/cava-pipewire.conf")]
        Component.onCompleted: Qt.callLater(root.startAnalyzer)
        stdout: SplitParser {
            onRead: line => {
                if (!root.wantsCava) return;
                if (line && line === root.previousFrame) {
                    root.frameAt = Date.now();
                    return;
                }
                const values = Catalog.spectrum(line);
                if (!values) return;
                root.previousFrame = line;
                root.frameAt = Date.now();
                root.cavaMissing = false;
                root.retries = 0;
                root.levels = values;
            }
        }
        onExited: {
            root.levels = [];
            if (!root.wantsCava || retryMeter.running) return;
            root.cavaMissing = true;
            root.pulseBackend = !root.pulseBackend;
            root.retries = Math.min(5,root.retries+1);
            retryMeter.restart();
        }
    }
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
        status.write(kind + (sound ? " native" : "") + (meterTiles || front.page === 0 || kind === "init" ? " tiles" : "") + "\n");
    }
    onHiddenChanged: {
        if (!hidden)
            update();
    }
    component LevelWriter: Process {
        required property string action
        property int pendingValue: -1

        function setLevel(value) {
            pendingValue = value;
            flush();
        }
        function flush() {
            if (running || pendingValue < 0) return;
            command = ["python3", root.base + "control.py", action, String(pendingValue)];
            pendingValue = -1;
            running = true;
        }
        onExited: Qt.callLater(flush)
    }
    LevelWriter { id: audioWriter; action: "volume" }
    LevelWriter { id: lightWriter; action: "light" }
    Timer {
        id: startingAudio
        running: true
        interval: 350
    }
    Connections {
        target: root.sound
        enabled: !startingAudio.running
        function onVolumesChanged() { edgeLevels.show("volume"); }
        function onMutedChanged() { edgeLevels.show("volume"); }
    }
    function setLevel(kind, value) {
        if (!Number.isFinite(value)) return;
        if (kind === "light" && (root.info.light ?? -1) >= 0) {
            lightWriter.setLevel(Math.max(3, Math.min(100, Math.round(value))));
        } else if (kind === "volume" && front.volume >= 0) {
            const percent = Math.max(0, Math.min(100, Math.round(value)));
            if (root.sound) {
                root.sound.volume = percent / 100;
                if (percent > 0 && root.sound.muted) root.sound.muted = false;
            } else audioWriter.setLevel(percent);
        } else return;
        edgeLevels.show(kind);
    }
    function barAction(name, arg) {
        if (name === "apps") root.switchApps();
        else if (name === "notes") root.edge = 1;
        else if (name === "volume" || name === "light") root.setLevel(name, Number(arg));
        else if (root.sound && name === "mute") {
            root.sound.muted = !root.sound.muted;
            edgeLevels.show("volume");
        } else if (root.sound && (name === "up" || name === "down")) {
            const delta = (root.preferences.volumeStep || 5) * (name === "up" ? 1 : -1);
            root.sound.volume = Math.min(1, Math.max(0, (front.volume + delta) / 100));
            edgeLevels.show("volume");
        } else root.run(name, arg);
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
        if (action === "play" && player.canTogglePlaying)
            player.togglePlaying();
        if (action === "prev" && player.canGoPrevious)
            player.previous();
        if (action === "next" && player.canGoNext)
            player.next();
        if (action === "seek" && player.canSeek)
            player.position = val;
    }
    SystemClock {
        id: clock
        precision: (!!root.preferences.widgetLayout?.analog || (root.editing && !!root.preferences.lockAnalog)) || root.preferences.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }
    Timer {
        interval: 3000
        repeat: true
        running: root.inbox && !root.resting && !root.hidden
        onTriggered: if (!tray.inMotion) root.update("inbox")
    }
    Timer {
        interval: front.page === 0 ? 4000 : (root.preferences.poll || 8) * 1000
        repeat: true
        running: !root.hidden && !root.resting
        onTriggered: {
            if (!front.inMotion && !tray.inMotion && !sides.inMotion)
                root.update(root.info.theme ? "tick" : "init");
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: !root.resting && !!root.player && (front.page === 0 || root.musicTile)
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
        onStarted: {
            root.update("init");
            if (root.inbox) root.update("inbox");
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const [kind, fields] = JSON.parse(line);
                    if (kind === "forget") return;
                    if (kind === "inbox") {
                        if (root.inbox || tray.shown) tray.stats = Object.assign({}, tray.stats, fields);
                        else if (!tray.shown) root.update("forget");
                        return;
                    }
                    if (Object.keys(fields).length > 0)
                        root.info = Object.assign({}, root.info, fields);
                    if (fields.recording) root.hidden = false;
                    if (kind === "light" || kind === "volume")
                        edgeLevels.show(kind);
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
        id: galleryUpdate
        interval: 200
        onTriggered: gallery.publishPartial()
    }
    Process {
        id: gallery
        property var batch: []
        property var previous: []
        command: ["python3", root.base + "theme.py"]
        function publishPartial() {
            if (!batch.length) return;
            const seen = new Set(batch.map(item => item.path));
            front.replaceCards(batch.concat(previous.filter(item => !seen.has(item.path))));
        }
        onExited: (code, status) => {
            galleryUpdate.stop();
            if (code === 0 && status === 0) front.replaceCards(batch.slice());
            else publishPartial();
            batch = [];
            previous = [];
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    gallery.batch.push(JSON.parse(line));
                    if (!galleryUpdate.running) galleryUpdate.start();
                } catch (e) {
                    console.warn("Image unavailable", e);
                }
            }
        }
    }
    IpcHandler {
        target: "ambar"
        function session(choice: int): void {
            if (writer.running || root.resting) return;
            root.leaveSettings();
            root.inbox = false;
            root.hidden = false;
            front.togglePower(choice === 1 ? 1 : 0);
        }
        function resting(value: bool): void { root.resting = value; }
        function health(): string { return root.desktopReady ? "ambar-panels" : "loading" }
        function spectrum(): string {
            if (!root.wantsCava) return "off";
            if (root.cavaMissing || !cavaProcess.running) return "stopped";
            if (root.levels.length !== 32) return "waiting";
            return "ready";
        }
        function side(number: int): void {
            if (number !== 1 && number !== 2 || root.editing) return;
            root.hidden = false;
            root.inbox = false;
            front.open(-1);
            root.edge = root.edge === number ? 0 : number;
        }
        function launcher(): void {
            root.switchApps();
        }
        function settings(): void {
            root.toggleSettings();
        }
        function toggle(page: int): void {
            if (writer.running || !front.validPages.includes(page))
                return;
            root.leaveSettings();
            if (page === 4) {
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
            root.leaveSettings();
            front.open(-1);
            root.inbox = false;
            root.hidden = !root.hidden;
        }
        function audioKey(action: string): void {
            if (["up","down","mute"].includes(action)) root.barAction(action,"");
        }
        function refresh(kind: string): void {
            if (kind === "status") {
                if (root.inbox) root.update("inbox");
                root.update("system");
                return;
            }
            if (kind === "volume") {
                if (root.sound) edgeLevels.show("volume");
                else root.update(kind);
                return;
            }
            root.pending = kind;
            delay.restart();
        }
        function layout(ws: int, label: string): void {
            let next = Object.assign({}, root.layouts);
            next[ws] = label;
            root.layouts = next;
            if (ws === front.current && !front.expanded) front.showOsd(root.displayLayout(ws));
            Hyprland.refreshWorkspaces();
            updateLayout.restart();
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
            id: parentWindow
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
            mask: Region {
                Region { item: desktop.soundTarget }
                Region { item: desktop.lightTarget }
                Region { item: desktop.musicTarget }
            }
            Wallpaper {
                id: backdrop
                anchors.fill: parent
                requested: root.info.wall || ""
                onDisplayedChanged: if (displayed && displayed === requested) root.desktopReady = true
                accent: front.p.amber
                sweepTime: front.wallTime
                effect: root.preferences.wallEffect || "circle"
                hold: front.opening && !front.expanded && !root.hidden
            }
            Loader {
                id: liveLayer
                anchors.fill: parent
                active: !root.resting && !!root.info.live && backdrop.displayed === backdrop.requested && !backdrop.moving
                property string base: root.base
                property string video: root.info.live || ""
                property int fadeTime: Math.min(185, front.wallTime)
                property bool fallback: false
                onVideoChanged: fallback = false
                source: fallback || GraphicsInfo.api === GraphicsInfo.Software ? "SoftwareWall.qml" : "LiveWall.qml"
                onStatusChanged: if (status === Loader.Error && !fallback) Qt.callLater(useFallback)
                function useFallback() { if (active) fallback = true; }
            }
            DesktopWidgets {
                id: desktop
                dashboardReveal: parentWindow.screen === panel.screen ? front.reveal : 0
                onCommand: (action,arg) => ["play","prev","next"].includes(action) ? root.music(action,0) : root.run(action,arg)
                anchors.fill: parent
                visible: !root.resting && !root.arranging && (root.preferences.widgetScreen === "all" || parentWindow.screen === panel.screen)
                preferences: root.preferences
                colors: front.p
                metrics: root.metrics
                levels: visible && root.meterVisible ? root.levels : []
                cavaMissing: root.cavaMissing
                now: clock.date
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
        implicitHeight: screen?.height || 436
        mask: Region {
            width: panel.width
            height: front.panelOpen ? panel.height : 46
            Region { item: front.layoutExpanded ? front.layoutRegion : null }
        }
        visible: !root.hidden
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 46
        color: "transparent"
        WlrLayershell.namespace: "ambar"
        readonly property var activeSpace: screen ? Hyprland.monitorFor(screen)?.activeWorkspace : null
        readonly property bool coveredByFullscreen: !!activeSpace?.lastIpcObject?.hasfullscreen
            || (activeSpace?.toplevels.values.some(window => window.wayland?.fullscreen) ?? false)
        WlrLayershell.layer: front.panelRaised && coveredByFullscreen ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: front.panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        Surface {
            id: front
            dockHost: shelf.contentItem
            bridge: tools
            scanning: gallery.running
            anchors.fill: parent
            stats: root.preview
            prefs: root.preferences
            weather: root.forecast
            appEntries: appSource.entries
            appIcons: appSource.icons
            onAppRequested: entry => {
                front.open(-1);
                if (!root.launchDesktopEntry(entry)) front.showOsd("Could not start " + entry.name);
            }
            onSettingsRequested: section => root.toggleSettings(section)
            onDrawerRequested: root.inbox = !root.inbox
            volume: root.sound ? Math.round(root.sound.volume * 100) : (root.info.volume ?? -1)
            muted: root.sound ? root.sound.muted : !!root.info.muted
            activeBar: !root.hidden
            onPageChanged: {
                if (page !== 2 && gallery.running)
                    stopScan.restart();
                if (page === 7) appSource.active = true;
                if (page === 0) root.update("overview");
                if (page >= 0)
                    root.inbox = false;
            }
            current: Hyprland.focusedWorkspace?.id || 1
            workspaceApps: appSource.workspaces(Hyprland.workspaces.values, showWorkspaceIcons)
            layoutName: root.displayLayout(current)
            now: clock.date
            levels: root.notchMeter && !panelOpen ? root.levels : []
            song: root.player?.trackTitle || ""
            artist: root.player?.trackArtist || ""
            cover: root.player?.trackArtUrl || ""
            playing: root.player?.isPlaying || false
            hasPlayer: !!root.player
            canSeek: !!root.player?.canSeek
            canPrevious: !!root.player?.canGoPrevious
            canNext: !!root.player?.canGoNext
            canToggle: !!root.player?.canTogglePlaying
            duration: Math.max(0, root.player?.length || 0)
            position: Math.max(0, root.trackTime)
            onLevelAdjustment: (kind, adjusting) => edgeLevels.hold(kind, adjusting)
            onInvoke: (name, arg) => {
                root.barAction(name,arg);
            }
            onWorkspace: number => Hyprland.dispatch("hl.dsp.focus({workspace=" + number + "})")
            onMedia: (action, value) => root.music(action, value)
            onScan: resume => {
                stopScan.stop();
                if (!gallery.running) {
                    gallery.batch = [];
                    gallery.previous = cards.slice();
                    gallery.running = true;
                }
            }
        }
    }
    PanelWindow {
        id: shelf
        anchors { left: true; right: true; top: true; bottom: true }
        screen: panel.screen
        color: "transparent"
        visible: front.docked && !root.hidden
        mask: Region {
            width: front.page === 2 ? shelf.width : 0
            height: front.page === 2 ? shelf.height : 0
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "ambar-gallery"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: front.page === 2 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        MouseArea {
            z: -1
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: front.open(-1)
        }
    }
    EdgeWindow {
        id: sides
        screen: panel.screen
        allowed: root.edgesAllowed
        p: front.p
        bridge: tools
        speed: front.sideTime
        effect: front.panelEffect
        portion: root.preferences.edgeWidth ?? 41
        handleStyle: root.preferences.edgeStyle || "subtle"
        side: root.edge
        onSelect: number => root.edge = number
    }
    PanelWindow {
        id: drawerWindow
        screen: panel.screen
        anchors { left: true; top: true; right: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: tray.shown
        mask: Region {
            width: root.inbox ? drawerWindow.width : 0
            height: root.inbox ? drawerWindow.height : 0
        }
        WlrLayershell.namespace: "ambar-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.inbox ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: { root.inbox = false; }
        }
        AmbarPanelSlot {
            leftEdge: false
            portion: root.preferences.edgeWidth ?? 41
            focus: root.inbox
            enabled: root.inbox
            Drawer {
                id: tray
                anchors.fill: parent
                p: front.p
                active: root.inbox
                link: root.info.link || "offline"
                address: root.preferences.address !== false && !root.info.private ? root.info.ip || "" : ""
                quiet: !!root.info.quiet
                recording: !!root.info.recording
                noticeIcon: name => Quickshell.iconPath(name, true)
                plugins: root.saved.plugins || ({})
                pluginIcon: name => Quickshell.iconPath(name, "application-x-executable")
                onLaunchPlugin: id => root.launchPlugin(id)
                speed: front.trayTime
                effect: front.panelEffect
                titleColor: root.preferences.popup && root.preferences.popup !== "auto" ? root.preferences.popup : front.p.amber
                showBody: root.preferences.preview ?? true
                onShownChanged: if (!shown) {
                    stats = ({});
                    root.update("forget");
                }
                onClose: root.inbox = false
                onInvoke: (name, arg) => {
                    if (name === "settings") root.toggleSettings();
                    else {
                        if (["network", "audio-output", "record", "record-stop"].includes(name)) root.inbox = false;
                        root.run(name, arg);
                    }
                }
            }
        }
    }
    EdgeLevels {
        id: edgeLevels
        screen: panel.screen
        p: front.p
        volume: front.volume
        muted: front.muted
        brightness: root.info.light ?? -1
        linger: root.preferences.feedback ?? 1350
        speed: Motion.duration(root.preferences, 290, 200)
        allowed: !root.hidden && !root.resting && !front.headerMenu
        onSetTo: (kind, percent) => root.setLevel(kind, percent)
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
        visible: root.editing || reveal > 0
        property real reveal: 0
        readonly property int speed: Motion.duration(root.preferences, 370, 260)
        mask: Region {
            width: root.editing ? options.width : 0
            height: root.editing ? options.height : 0
        }
        Connections {
            target: root
            function onEditingChanged() {
                Motion.retarget(settingsMotion, options.reveal, root.editing ? 1 : 0,
                    options.speed * (root.editing ? 1 : 0.78));
            }
        }
        onSpeedChanged: if (!speed) Motion.retarget(settingsMotion, reveal, root.editing ? 1 : 0, 0)
        NumberAnimation {
            id: settingsMotion
            target: options
            property: "reveal"
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.glide
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "ambar-settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        Loader {
            id: editor
            active: root.editing || root.heldDraft || options.reveal > 0
            enabled: root.editing
            onActiveChanged: root.settingsSession++
            anchors.fill: parent
            focus: root.editing
            sourceComponent: Settings {
                reveal: options.reveal
                now: clock.date
                metrics: root.metrics
                levels: root.arranging && root.meterVisible ? root.levels : []
                cavaMissing: root.cavaMissing
                finding: places.running && places.session === root.settingsSession
                onLookup: (mode, query) => {
                    if (places.running) return;
                    places.session = root.settingsSession;
                    places.answered = false;
                    places.command = ["python3",root.base+"places.py",mode,query];
                    places.running = true;
                }
                appIcons: appSource.icons
                original: root.saved
                defaults: root.info.defaults || ({})
                stats: root.info
                timeLabel: Qt.formatTime(clock.date, root.preferences.hour12 ? "h:mm AP" : "HH:mm")
                errorText: root.saveError
                saving: writer.running
                onWallpaperRequested: {
                    root.editing = false;
                    root.hidden = false;
                    front.open(2);
                }
                onCancel: if (!writer.running) root.editing = false
                onCommit: values => {
                    root.pendingSave = values;
                    root.saveError = "";
                    writer.command = ["python3", root.base + "preferences.py", JSON.stringify(values)];
                    writer.running = true;
                }
            }
        }
    }
}
