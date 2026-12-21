import QtQuick
import "WidgetCatalog.js" as Catalog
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
    property bool resting: false
    onRestingChanged: {
        if (resting) appsOpen = false;
        else if (weatherCity !== "Off") weatherDelay.restart();
    }
    property string forecast: ""
    readonly property string weatherCity: preferences.widgetLayout?.weather || preferences.lockWeather ? (preferences.weatherCity || "Off") : "Off"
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
    readonly property bool edgesAllowed: !hidden && !arranging && !editing && !inbox && !appsOpen && sessionChoice < 0 && !front.expanded
    onEdgesAllowedChanged: if (!edgesAllowed) edge = 0
    DeskBridge { id: tools; base: root.base }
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
    Process {
        id: places
        property int session: 0
        property bool answered: false
        stdout: SplitParser {
            onRead: line => {
                places.answered = true;
                if (!editor.item || places.session !== root.settingsSession) return;
                try { editor.item.locationResults(JSON.parse(line)); }
                catch (e) { editor.item.locationResults({error:"Could not read location results."}); }
            }
        }
        onExited: (code,status) => {
            if (!answered && editor.item && session === root.settingsSession)
                editor.item.locationResults({error:"Location search unavailable. Try again."});
        }
    }
    property int settingsSession: 0
    onEditingChanged: settingsSession++
    property bool appsOpen: false
    function rofi() {
        appsOpen = false;
        run("apps","");
    }
    function switchApps() {
        if (editing || resting || sessionChoice >= 0) return;
        edge = 0;
        inbox = false;
        front.open(-1);
        appsOpen = !appsOpen;
    }
    property bool editing: false
    property string saveError: ""
    property var pendingSave: ({})
    property var saved: info.preferences || ({})
    readonly property var preferences: editing && editor.item ? editor.item.draft : saved
    readonly property var preview: editing && editor.item ? Object.assign({}, info, { theme: editor.item?.base || root.info.theme }) : info
    function settings() {
        appsOpen = false;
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
                    root.info = Object.assign({}, root.info, { theme: editor.item?.base || root.info.theme });
                    root.update("reset");
                }
                if (["tiling","gapInner","gapOuter","windows","spaces","corners","windowSpeed","border","blur","shadow","launcherMotion"]
                        .some(key => root.pendingSave[key] !== root.saved[key])) {
                    root.layouts = ({});
                    Hyprland.refreshWorkspaces();
                }
                root.saved = root.pendingSave;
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
    readonly property bool arranging: editing && !!editor.item?.arranging
    readonly property bool meterTiles: !!(preferences.widgetLayout?.temp || preferences.widgetLayout?.cpu || preferences.widgetLayout?.system || preferences.widgetLayout?.disk)
    onMeterTilesChanged: if (meterTiles && status.running) update("tick")
    readonly property bool musicTile: !!preferences.widgetLayout?.music
    readonly property bool meterVisible: !!(preferences.widgetLayout?.cava || preferences.widgetLayout?.orbit)
    readonly property bool wantsCava: !resting && (front.wantsSpectrum || meterVisible)
    property var levels: []
    property bool cavaMissing: false
    property int retries: 0
    property bool pulseBackend: false
    property int silentRetries: 0
    property double frameAt: 0
    property double changedAt: 0
    property string previousFrame: ""
    function startAnalyzer() {
        if (!wantsCava || retryMeter.running || cavaProcess.running) return;
        frameAt = changedAt = Date.now();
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
    onSinkChanged: if (cavaProcess && cavaProcess.running) restartAnalyzer()
    onWantsCavaChanged: {
        retryMeter.stop();
        levels = [];
        silentRetries = 0;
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
            else if (front.wantsSpectrum && now-root.changedAt > 5000*Math.pow(2,root.silentRetries)) {
                root.silentRetries = Math.min(4,root.silentRetries+1);
                root.restartAnalyzer(true);
            }
        }
    }
    Process {
        id: cavaProcess
        command: ["cava","-p",root.base+(root.pulseBackend ? "preset/cava-widgets.conf" : "preset/cava-pipewire.conf")]
        Component.onCompleted: Qt.callLater(root.startAnalyzer)
        stdout: SplitParser {
            onRead: line => {
                if (!root.wantsCava) return;
                const values = Catalog.spectrum(line);
                if (!values) return;
                root.frameAt = Date.now();
                if (line !== root.previousFrame) {
                    if (root.previousFrame && values.some(v => v > 0)) root.silentRetries = 0;
                    root.previousFrame = line;
                    root.changedAt = root.frameAt;
                }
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
        status.write(kind + (sound ? " native" : "") + (meterTiles ? " tiles" : "") + "\n");
    }
    onHiddenChanged: {
        if (!hidden)
            update();
    }
    function barAction(name, arg) {
        if (name === "apps") root.switchApps();
        else if (name === "notes") root.edge = 1;
        else if (root.sound && name === "mute") root.sound.muted = !root.sound.muted;
        else if (root.sound && ["up", "down", "volume"].includes(name)) {
            const delta = (root.preferences.volumeStep || 5) * (name === "up" ? 1 : -1);
            const v = name === "volume" ? Number(arg) : front.volume + delta;
            root.sound.volume = Math.min(1, Math.max(0, v/100));
            front.showVolume();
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
        precision: (!!root.preferences.widgetLayout?.analog || (root.editing && !!root.preferences.lockAnalog)) || root.preferences.seconds || root.info.recording > 0 || root.info.voice > 0 ? SystemClock.Seconds : SystemClock.Minutes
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
        running: !root.resting && !!root.player && (front.page === 1 || root.musicTile)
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
                    if (fields.voice || fields.recording) root.hidden = false;
                    if (kind === "light")
                        front.showOsd("Brightness   " + front.percent(root.info.light));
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
    Process {
        id: gallery
        property var batch: []
        property bool complete: false
        command: ["python3", root.base + "theme.py"]
        onExited: (code, status) => {
            complete = code === 0 && status === 0;
            if (complete) front.replaceCards(batch.slice());
            batch = [];
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const pic = JSON.parse(line);
                    gallery.batch.push(pic);
                    if (pic.live && front.liveMode && (!front.matches.length || gallery.batch.length % 4 === 0) ||
                            !front.cards.length && (gallery.batch.length === 4 && !root.info.live || gallery.batch.length === 64 ||
                            gallery.batch.length > 4 && pic.path === root.info.path))
                        front.replaceCards(gallery.batch.slice());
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
            root.appsOpen = false;
            root.inbox = false;
            front.open(-1);
            root.sessionChoice = root.sessionChoice >= 0 ? -1 : (choice === 1 ? 1 : 0);
        }
        function resting(value: bool): void { root.resting = value; }
        function health(): string { return "ambar-panels" }
        function spectrum(): string {
            if (!root.wantsCava) return "off";
            if (root.cavaMissing || !cavaProcess.running) return "stopped";
            if (root.levels.length !== 32) return "waiting";
            return "ready";
        }
        function side(number: int): void {
            if (number !== 1 && number !== 2 || root.editing || root.sessionChoice >= 0) return;
            root.hidden = false;
            root.inbox = false;
            front.open(-1);
            root.appsOpen = false;
            root.edge = root.edge === number ? 0 : number;
        }
        function launcher(): void {
            root.switchApps();
        }
        function settings(): void {
            root.settings();
        }
        function toggle(page: int): void {
            if (writer.running)
                return;
            root.editing = false;
            root.appsOpen = false;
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
            root.appsOpen = false;
            front.open(-1);
            root.inbox = false;
            root.hidden = !root.hidden;
            if (root.hidden) root.keepAwake = false;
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
                if (root.sound) front.showVolume();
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
                accent: front.p.amber
                sweepTime: front.wallTime
                effect: root.preferences.wallEffect || "dissolve"
                hold: front.opening && !front.expanded && !root.hidden
            }
            Loader {
                id: liveLayer
                anchors.fill: parent
                active: !root.resting && !!root.info.live && backdrop.displayed === backdrop.requested && !backdrop.moving
                property string base: root.base
                property string video: root.info.live || ""
                property bool fallback: false
                onVideoChanged: fallback = false
                source: fallback || GraphicsInfo.api === GraphicsInfo.Software ? "SoftwareWall.qml" : "LiveWall.qml"
                onStatusChanged: if (status === Loader.Error && !fallback) Qt.callLater(useFallback)
                function useFallback() { if (active) fallback = true; }
            }
            DesktopWidgets {
                id: desktop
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
        implicitHeight: Math.min(402, screen?.height || 402)
        mask: Region {
            width: panel.width
            height: front.notched ? Math.min(panel.height, Math.ceil(front.hitBottom) + 1) : 46
        }
        HyprlandFocusGrab {
            windows: [panel]
            active: front.notched && panel.visible
            onCleared: {
                if (front.notched)
                    front.open(-1);
            }
        }
        visible: !root.hidden
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 46
        color: "transparent"
        WlrLayershell.namespace: "ambar"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: front.notched ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        Surface {
            id: front
            levels: front.wantsSpectrum ? root.levels : []
            dockHost: shelf.contentItem
            bridge: tools
            scanning: gallery.running
            anchors.fill: parent
            stats: root.preview
            prefs: root.preferences
            awake: root.keepAwake
            onSettingsRequested: root.settings()
            onDrawerRequested: root.inbox = !root.inbox
            volume: root.sound ? Math.round(root.sound.volume * 100) : (root.info.volume ?? -1)
            muted: root.sound ? root.sound.muted : !!root.info.muted
            activeBar: !root.hidden
            onPageChanged: {
                if (page !== 2 && gallery.running)
                    stopScan.restart();
                if (page === 0)
                    root.update("overview");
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
            onInvoke: (name, arg) => root.barAction(name,arg)
            onWorkspace: number => Hyprland.dispatch("hl.dsp.focus({workspace=" + number + "})")
            onMedia: (action, value) => root.music(action, value)
            onScan: resume => {
                stopScan.stop();
                if (resume && cards.length && !gallery.running && gallery.complete) return;
                if (!gallery.running) {
                    gallery.complete = false;
                    gallery.batch = [];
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
        visible: front.docked && !root.hidden && root.edge === 0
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
        WlrLayershell.namespace: "ambar-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.inbox ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: { root.inbox = false; }
        }
        MouseArea { anchors.fill: tray; visible: tray.shown; acceptedButtons: Qt.AllButtons }
        Drawer {
            id: tray
            anchors { top: parent.top; right: parent.right; bottom: parent.bottom }
            anchors.topMargin: 52
            anchors.bottomMargin: 11
            width: 338
            p: front.p
            active: root.inbox
            speed: front.trayTime
            effect: front.panelEffect
            titleColor: root.preferences.popup && root.preferences.popup !== "auto" ? root.preferences.popup : front.p.amber
            showBody: root.preferences.preview ?? true
            onShownChanged: if (!shown) {
                stats = ({});
                root.update("forget");
            }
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
        visible: root.editing || root.appsOpen
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "ambar-settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Loader {
            id: appLoader
            anchors.fill: parent
            active: root.appsOpen
            focus: active
            source: "AppSource.qml"
            onLoaded: {
                item.p = Qt.binding(() => front.p);
                item.prefs = Qt.binding(() => root.preferences);
                item.dismiss.connect(() => root.appsOpen = false);
                item.fallback.connect(() => root.rofi());
                item.activateSearch();
            }
            onStatusChanged: if (status === Loader.Error && root.appsOpen) root.rofi()
        }
        Loader {
            id: editor
            active: root.editing
            anchors.fill: parent
            focus: active
            sourceComponent: Settings {
                now: clock.date
                metrics: root.metrics
                levels: root.arranging && root.meterVisible ? root.levels : []
                cavaMissing: root.cavaMissing
                finding: places.running
                onLookup: (mode, query) => {
                    if (places.running) return;
                    places.session = root.settingsSession;
                    places.answered = false;
                    places.command = ["python3",root.base+"places.py",mode,query];
                    places.running = true;
                }
                original: root.saved
                defaults: root.info.defaults || ({})
                stats: root.info
                timeLabel: front.clockText
                errorText: root.saveError
                saving: writer.running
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
