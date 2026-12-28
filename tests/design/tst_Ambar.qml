pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "WidgetCatalog.js" as Catalog

Item {
    id: scene
    width: 1024
    height: 768
    AmbarFonts { id: fonts }

    readonly property var widgetDefaults: ({
        widgetLayout: {
            digital: [140, 30, 100], analog: [775, 140, 100], cpu: [100, 500, 100]
        },
        widgetStyles: {
            cpu: { color: "#78efce", surface: "#d4ece8" },
            digital: { color: "#eac18b", surface: "#3c354b" }
        },
        widgetGradient: 18,
        widgetShadow: 20,
        animations: false
    })

    DesktopWidgets {
        id: widgets
        anchors.fill: parent
        preferences: settings.draft
        metrics: ({ cpu: 24 })
    }
    Surface {
        id: bar
        width: scene.width; height: scene.height
        now: new Date(2026, 11, 25, 23, 10)
        stats: ({ user: "ambar", host: "hyprland", link: "wifi", pct: 83, volume: 50, light: 45 })
    }
    Settings {
        id: settings
        anchors.fill: parent
        original: scene.widgetDefaults
        defaults: scene.widgetDefaults
        visible: false
    }
    SignalSpy { id: invocations; target: bar; signalName: "invoke" }

    SignalSpy { id: spaces; target: bar; signalName: "workspace" }
    SignalSpy { id: player; target: bar; signalName: "media" }
    SignalSpy { id: appRequest; target: bar; signalName: "appRequested" }

    Component {
        id: drawerFixture
        Drawer {
            p: bar.p
            width: 360
            height: 600
            speed: 240
        }
    }

    Component {
        id: edgeFixture
        EdgePane {
            leftEdge: true
            opened: false
            p: bar.p
            bridge: null
            portion: 41
            speed: 240
            effect: "glide"
        }
    }

    Component { id: lockFixture; LockView { anchors.fill: parent } }

    TestCase {
        name: "Ambar"
        when: windowShown

        function init() {
            bar.open(-1);
            bar.width = scene.width;
            bar.playing = false;
            bar.song = "";
            bar.current = 1;
            bar.workspaceApps = {};
            bar.appEntries = [];
            bar.now = new Date(2026, 11, 25, 23, 10);
            bar.prefs = { animations: false };
            settings.draft = settings.original;
            settings.styleWidgetIndex = 0;
            settings.visible = false;
            widgets.levels = [];
            invocations.clear();
            spaces.clear();
            player.clear();
            appRequest.clear();
        }

        function test_bundledFonts() {
            compare(fonts.count, 7);
            for (let i = 0; i < fonts.count; ++i)
                tryCompare(fonts.objectAt(i), "status", FontLoader.Ready);
            verify(Qt.fontFamilies().includes("Clarity City"));
            verify(Qt.fontFamilies().includes("Bebas Neue"));
        }

        function test_singleDashboardAndLauncher() {
            verify(!findChild(bar, "notchOverview").visible);
            compare(findChild(bar, "notchIdentity").font.pixelSize, 14);
            bar.open(0);
            compare(bar.reveal, 1);
            const dashboard = findChild(bar, "notchOverview");
            verify(dashboard.visible);
            for (const name of ["calendarContent", "playerContent", "notchBrightness", "overviewActions"])
                verify(findChild(dashboard, name)?.visible, name);
            compare(findChild(dashboard, "overviewTab0"), null);
            const silhouette = findChild(bar, "notchSilhouette");
            compare(silhouette.height, findChild(bar, "notchViewport").height);
            bar.open(-1);
            for (const oldPage of [1, 3, 5, 6]) {
                bar.open(oldPage);
                compare(bar.page, -1);
            }
            bar.open(0);
            mouseClick(findChild(dashboard, "dashboardApps"));
            compare(bar.page, 7);
            const launcher = findChild(bar, "launcherPanel");
            const viewport = findChild(bar, "notchViewport");
            verify(launcher.visible);
            verify(!dashboard.visible);
            verify(bar.notched);
            compare(bar.reveal, 1);
            verifyLauncherFits(viewport, launcher);
            bar.open(0);
            compare(bar.reveal, 1);
            verify(dashboard.visible);
            verify(!launcher.visible);
        }

        function test_notchReversesAnimation() {
            bar.prefs = { animations: true, motion: 220, notchEffect: "spring" };
            const west = findChild(bar, "workspaces");
            const east = findChild(bar, "indicators");
            const startWest = west.width;
            const startEast = east.width;
            bar.open(0);
            compare(west.width, startWest);
            compare(east.width, startEast);
            tryVerify(() => bar.reveal > 0.2 && bar.reveal < 0.9);
            verify(west.width < startWest && east.width < startEast);
            const aperture = findChild(bar, "notchAperture");
            const content = findChild(bar, "notchOverview");
            verifyAperture(aperture, content);
            const midWest = west.width;
            const midEast = east.width;
            bar.open(-1);
            compare(west.width, midWest);
            compare(east.width, midEast);
            tryVerify(() => bar.reveal === 0 && !bar.inMotion);
            compare(west.width, startWest);
            compare(east.width, startEast);
            verify(!findChild(bar, "notchOverview").visible);
        }

        function verifyAperture(aperture, content) {
            const viewport = findChild(bar, "notchViewport");
            verify(aperture.clip);
            verify(aperture.x > 0 && aperture.y > 0);
            verify(aperture.x + aperture.width < viewport.width);
            verify(aperture.y + aperture.height < viewport.height);
            const left = content.mapToItem(aperture, 0, 0).x;
            const right = content.mapToItem(aperture, content.width, 0).x;
            fuzzyCompare(right - left, content.width * bar.full / bar.contentWidth, 0.01);
            if (content.objectName === "launcherPanel")
                fuzzyCompare(left, 0, 0.01);
            else
                fuzzyCompare(left + right, aperture.width, 0.01);
        }

        function test_notchGeometryThroughoutExpansion() {
            bar.current = 9;
            const west = findChild(bar, "workspaces");
            const east = findChild(bar, "indicators");
            const notch = findChild(bar, "notch");
            const highlight = findChild(west, "workspaceHighlight");
            const active = findChild(west, "space9");
            const overview = findChild(bar, "notchOverview");
            const aperture = findChild(bar, "notchAperture");
            bar.open(0);
            for (const screenWidth of [800, 1024, 1280, 1920]) {
                bar.width = screenWidth;
                bar.prefs = { animations: false, notchEffect: "spring", seconds: true, hour12: true };
                for (let step = 0; step <= 20; ++step) {
                    bar.reveal = step / 20;
                    verify(west.visible && east.visible);
                    verify(west.x + west.width < notch.x - 18);
                    verify(east.x > notch.x + notch.width + 18);
                    verifyAperture(aperture, overview);
                    verify(active.visible && active.enabled);
                    fuzzyCompare(active.mapToItem(west, active.width / 2, 0).x,
                                 highlight.x + highlight.width / 2, 0.01);
                }
            }
            bar.open(-1);
        }

        function verifyLauncherFits(viewport, launcher) {
            const topLeft = launcher.mapToItem(viewport, 0, 0);
            const bottomRight = launcher.mapToItem(viewport, launcher.width, launcher.height);
            verify(topLeft.x >= 0 && topLeft.y >= 0);
            verify(bottomRight.x <= viewport.width && bottomRight.y <= viewport.height);
        }

        function test_launcherAnimationAndKeyboard() {
            bar.appEntries = [{name: "Calculator", id: "calc"}, {name: "Terminal", id: "term"}];
            bar.prefs = { animations: true, motion: 220 };
            bar.toggle(7);
            const launcher = findChild(bar, "launcherPanel");
            const search = findChild(launcher, "applicationSearch");
            const viewport = findChild(bar, "notchViewport");
            verify(search.activeFocus);
            keyClick(Qt.Key_T);
            compare(search.text.toLowerCase(), "t");
            tryVerify(() => bar.reveal > 0);
            verifyAperture(findChild(bar, "notchAperture"), launcher);
            tryVerify(() => bar.reveal === 1 && !bar.inMotion);
            verifyLauncherFits(viewport, launcher);
            keyClick(Qt.Key_Return);
            compare(appRequest.count, 1);
            compare(appRequest.signalArguments[0][0].id, "term");

            keyClick(Qt.Key_Escape);
            compare(bar.page, -1);
            verify(launcher.visible);
            verify(!findChild(bar, "notchOverview").visible);
            tryVerify(() => bar.reveal === 0 && !bar.inMotion);
            verify(!launcher.visible);
            bar.toggle(7);
            compare(search.text, "");
            verify(search.activeFocus);
            bar.toggle(7);
            compare(bar.page, -1);
        }

        function test_launcherHonorsItsMotionSetting() {
            bar.prefs = { animations: true, launcherMotion: "off" };
            bar.open(7);
            compare(bar.reveal, 1);
            compare(bar.inMotion, false);
            bar.open(-1);
            compare(bar.reveal, 0);
            bar.open(0);
            verify(bar.inMotion);
            tryVerify(() => bar.reveal === 1 && !bar.inMotion);
        }

        function test_drawerReversesAndReleasesInput() {
            const drawer = createTemporaryObject(drawerFixture, scene);
            verify(drawer);
            drawer.active = true;
            tryVerify(() => drawer.progress > 0.1 && drawer.progress < 1);
            const midpoint = drawer.progress;
            drawer.active = false;
            compare(drawer.progress, midpoint);
            verify(drawer.shown);
            verify(!drawer.enabled);
            drawer.active = true;
            tryCompare(drawer, "progress", 1);
            drawer.active = false;
            drawer.speed = 0;
            compare(drawer.progress, 0);
            verify(!drawer.shown);
        }

        function test_sidePaneReversesAndReleasesInput() {
            const side = createTemporaryObject(edgeFixture, scene);
            verify(side);
            side.opened = true;
            tryVerify(() => side.slide > 0.1 && side.slide < 1);
            const midpoint = side.slide;
            side.opened = false;
            compare(side.slide, midpoint);
            verify(side.visible);
            verify(!side.enabled);
            side.opened = true;
            tryCompare(side, "slide", 1);
            side.opened = false;
            side.speed = 0;
            compare(side.slide, 0);
            verify(!side.visible);
        }

        function test_panelSymmetry() {
            const screen = createTemporaryQmlObject("import QtQuick; Item {}", scene);
            const left = createTemporaryObject(edgeFixture, screen, {speed: 0, opened: true});
            const right = createTemporaryObject(edgeFixture, screen, {leftEdge: false, speed: 0, opened: true});
            for (const [w, h, portion] of [[800,480,36],[1024,768,50],[1920,1080,41]]) {
                screen.width = w;
                screen.height = h;
                left.portion = right.portion = portion;
                const a = left.mapToItem(screen, 0, 0);
                const b = right.mapToItem(screen, right.width, 0);
                fuzzyCompare(a.x, 10, 0.01);
                fuzzyCompare(w - b.x, a.x, 0.01);
                fuzzyCompare(a.y, b.y, 0.01);
                verify(a.y >= 50.99);
                verify(right.mapToItem(screen, 0, right.height).y <= h - 9.99);
            }
        }

        function test_lockAppearance() {
            const lock = createTemporaryObject(lockFixture, scene, {
                prefs: {animations: false, lockAnalog: true, palette: {amber: "#eec094"}}
            });
            compare(lock.p.amber, Qt.color("#eec094"));
            lock.prompt();
            verify(lock.authenticating);
            compare(lock.field.echoMode, TextInput.NoEcho);
            lock.home();
            lock.prefs = {animations: false, accent: "#ab9aff", lockAgenda: true};
            compare(lock.p.amber, Qt.color("#ab9aff"));
            verify(!lock.authenticating);
            compare(lock.blend, 0);
        }

        function test_lateralPanelControlsOnShortScreen() {
            const screen = createTemporaryQmlObject("import QtQuick; Item { width: 800; height: 480 }", scene);
            const left = createTemporaryObject(edgeFixture, screen, { speed: 0, opened: true });
            tryVerify(() => findChild(left, "noteEditor")?.visible);
            const editor = findChild(left, "noteEditor");
            const pad = findChild(left, "pad");
            const paper = findChild(pad, "notePaper");
            const footer = findChild(pad, "noteActions");
            verify(paper.y + paper.height < footer.y);
            mouseClick(editor);
            for (const letter of "Ambar") keyClick(letter);
            verify(findChild(pad, "copyNote").enabled);
            mouseClick(findChild(pad, "tool1"));
            verify(findChild(pad, "paintCanvas").visible);
            mouseClick(findChild(pad, "tool0"));
            compare(editor.text, "Ambar");
            left.dismiss.connect(() => left.opened = false);
            mouseClick(findChild(pad, "closeSidePanel"));
            verify(!left.visible);

            const right = createTemporaryObject(edgeFixture, screen, { leftEdge: false, speed: 0, opened: true });
            tryVerify(() => findChild(right, "activity")?.visible);
            const activity = findChild(right, "activity");
            activity.tasks = [
                {id: "1", name: "Terminal", pid: 1, cpu: 0.1, ram: 12, can: true},
                {id: "2", name: "Ambar", pid: 2, cpu: 0.3, ram: 20, can: true}
            ];
            const search = findChild(activity, "activitySearch");
            const list = findChild(activity, "processList");
            compare(list.count, 2);
            mouseClick(search);
            for (const letter of "Ambar") keyClick(letter);
            compare(list.count, 1);
            mouseClick(findChild(activity, "activityTab2"));
            compare(activity.tab, 2);
            compare(search.text, "");
            verify(list.height > 0);
        }

        function test_compactNotificationActionsFit() {
            const drawer = createTemporaryObject(drawerFixture, scene, {
                width: 284, height: 380, speed: 0, active: true,
                stats: { notices: [{ id: 7, app: "Ambar", title: "Test", body: "Notification", live: true }] }
            });
            const list = findChild(drawer, "notificationList");
            tryCompare(list, "count", 1);
            waitForRendering(drawer);
            const settingsButton = findChild(drawer, "quickSettings");
            const buttonCorner = settingsButton.mapToItem(drawer, settingsButton.width, settingsButton.height);
            verify(buttonCorner.x < drawer.width && buttonCorner.y < drawer.height);
            const commands = [];
            drawer.invoke.connect((name, arg) => commands.push([name, arg]));
            mouseClick(findChild(drawer, "clearInbox"));
            compare(commands, [["clear-notices", ""]]);
            compare(list.count, 0);
        }

        function test_layoutPrecedesTheStatusAndOpensOptions() {
            waitForRendering(bar);
            const status = findChild(bar, "indicators");
            const layout = findChild(status, "layoutSwitch");
            const network = findChild(status, "networkIndicator");
            verify(layout.visible && network.visible);
            verify(layout.x + layout.width < network.x);
            const spaces = findChild(bar, "workspaces");
            verify(spaces.x > 0);
            compare(scene.width - status.x - status.width, spaces.x);
            verify(status.y > 0 && status.y + status.height <= 46);
            compare(spaces.y, status.y);
            compare(findChild(bar, "notch").y, 0);
            mouseClick(layout);
            verify(findChild(bar, "layoutPicker").visible);
            verify(findChild(bar, "layoutOption-master").visible);
        }

        function test_captureRemainsAnIndependentSingleAction() {
            bar.open(8);
            verify(!bar.notched);
            const capture = findChild(bar, "recordHit");
            verify(capture.visible);
            mouseClick(capture, capture.width / 2, capture.height / 2, Qt.RightButton);
            compare(invocations.count, 1);
            compare(Array.from(invocations.signalArguments[0]), ["record", "region-audio"]);
            compare(bar.page, -1);
        }

        function test_workspacesWithoutLauncher() {
            bar.current = 4;
            bar.workspaceApps = { 4: {name: "Ambar Studio"}, 3: {name: "Terminal"} };
            waitForRendering(bar);
            compare(findChild(bar, "notchIdentity").text, "ambar@hyprland");
            compare(findChild(bar, "focusedApplication").text, "Ambar Studio");
            for (const n of [1, 3, 9]) {
                const target = findChild(bar, "space" + n);
                verify(target?.visible);
                mouseClick(target);
                compare(spaces.signalArguments[spaces.count - 1][0], n);
            }
            compare(findChild(bar, "barLauncher"), null);
        }

        function test_workspaceLightMovesWithoutResizing() {
            bar.prefs = { animations: true, motion: 220, spaces: "pan", windowSpeed: 100 };
            bar.workspaceApps = { 4: {name: "Ambar Studio With A Long Window Name"} };
            const rail = findChild(bar, "workspaces");
            const highlight = findChild(rail, "workspaceHighlight");
            const firstSpace = findChild(rail, "space1");
            const fourthSpace = findChild(rail, "space4");
            compare(rail.workspaceTime, 320);
            compare(firstSpace.width, fourthSpace.width);
            const firstX = highlight.x;
            const railWidth = rail.width;
            bar.current = 4;
            verify(fourthSpace.active);
            verify(!firstSpace.active);
            compare(rail.width, railWidth);
            tryCompare(highlight, "x", firstX + 3 * firstSpace.width);
            const center = fourthSpace.mapToItem(rail, fourthSpace.width / 2, 0).x;
            compare(highlight.x + highlight.width / 2, center);
            verify(Array.from(fourthSpace.children).every(child => typeof child.text !== "string"));
            bar.prefs = { animations: true, spaces: "off" };
            bar.current = 1;
            compare(highlight.x, firstX);
        }

        function test_readingsDoNotRebuildThePalette() {
            const original = bar.stats;
            try {
                bar.stats = Object.assign({}, original, {theme: {amber: "#b77341"}});
                const palette = bar.p;
                compare(palette.amber, Qt.color("#b77341"));
                bar.stats = Object.assign({}, bar.stats, {cpu: 52, ram: "3 GiB"});
                verify(bar.p === palette);
                bar.stats = Object.assign({}, original, {theme: {amber: "#d9a164"}});
                compare(bar.p.amber, Qt.color("#d9a164"));
            } finally {
                bar.stats = original;
            }
        }

        function test_shellSurfacesFollowPaletteWithFixedAccent() {
            const original = bar.stats;
            try {
                bar.prefs = { animations: false, accent: "#e9bd87" };
                bar.stats = Object.assign({}, original, { theme: { bg: "#1c0a10", panel: "#401a22" } });
                const warm = bar.p;
                verify(warm.bg.r > warm.bg.b);
                bar.stats = Object.assign({}, original, { theme: { bg: "#17283c", panel: "#26384f" } });
                compare(bar.p.amber, warm.amber);
                verify(bar.p.bg.b > bar.p.bg.r);
                verify(bar.p.panel.b > warm.panel.b);
                verify(bar.p.control !== warm.control);
            } finally {
                bar.stats = original;
            }
        }

        function test_timeOfDayAndPlayer() {
            bar.open(0);
            const horizon = findChild(bar, "timeLandscape");
            verify(horizon.night);
            bar.now = new Date(2026, 11, 26, 12, 0);
            verify(!horizon.night);
            compare(horizon.phase, 0.5);
            const play = findChild(bar, "playOrLaunch");
            waitForRendering(bar);
            mouseClick(play);
            compare(bar.page, 7);
            bar.open(-1);
            bar.song = "Ambar";
            bar.playing = true;
            mouseMove(bar, 20, 120);
            compare(findChild(bar, "notchIdentity").text, bar.song);
            bar.open(0);
            waitForRendering(bar);
            mouseClick(play);
            compare(player.signalArguments[0][0], "play");
        }

        function test_screenSizes() {
            bar.song = "A very long track title that will take more room than we have";
            bar.playing = true;
            bar.workspaceApps = { 1: {name: "A very long application name"} };
            bar.prefs = { animations: false, hour12: true, seconds: true };
            const west = findChild(bar, "workspaces");
            const east = findChild(bar, "indicators");
            const notch = findChild(bar, "notch");
            for (const width of [800, 1024, 1280, 1366, 1920, 2560]) {
                bar.width = width;
                for (const page of [-1, 0, 7]) {
                    bar.open(page);
                    waitForRendering(bar);
                    verify(west.visible && east.visible, "Both wings at " + width + " / " + page);
                    verify(west.x + west.width < notch.x - 18);
                    verify(east.x > notch.x + notch.width + 18);
                    const time = findChild(bar, "barClock");
                    verify(time.mapToItem(east, time.width, 0).x <= east.width);
                }
            }
        }

        function test_stackedClock() {
            settings.section = 18;
            settings.styleWidgetIndex = Catalog.entries.findIndex(entry => entry[0] === "digital");
            settings.visible = true;
            waitForRendering(settings);
            const switcher = findChild(settings, "stackedTime");
            verify(switcher.visible);
            mouseClick(switcher);
            compare(settings.draft.widgetStyles.digital.stacked, true);
            const tile = findChild(widgets, "widgetTile-digital");
            verify(tile.height > tile.width);
            compare(findChild(widgets, "digitalClock").family, "Inter");
            mouseClick(switcher);
            verify(tile.width > tile.height);
            compare(settings.draft.widgetStyles.digital.surface, "#3c354b");
        }

        function test_widgetPickersKeepKeyboardAndPointerSelection() {
            settings.section = 18;
            settings.visible = true;
            waitForRendering(settings);
            const picker = findChild(settings, "styleWidgetPicker");
            verify(picker.visible);
            compare(picker.currentText, "Calendar");
            compare(picker.background.color, settings.surface.control);
            mouseClick(picker);
            tryCompare(picker.popup, "opened", true);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Return);
            compare(settings.styleWidgetIndex, 1);
            tryCompare(picker.popup, "visible", false);

            const font = findChild(settings, "widgetFontPicker");
            mouseClick(font);
            tryCompare(font.popup, "opened", true);
            const options = font.popup.contentItem;
            const inter = options.itemAtIndex(1);
            verify(inter?.visible);
            mouseClick(inter);
            compare(settings.activeWidgetStyle.family, "Inter");
            tryCompare(font.popup, "visible", false);

            mouseClick(font);
            tryCompare(font.popup, "opened", true);
            keyClick(Qt.Key_Escape);
            tryCompare(font.popup, "visible", false);
            compare(settings.activeWidgetStyle.family, "Inter");
            verify(settings.visible);

            const opacity = findChild(settings, "widgetOpacitySlider");
            mouseClick(opacity, opacity.width / 2, opacity.height / 2);
            verify(Math.abs(settings.activeWidgetStyle.opacity - 50) <= 1);
        }

        function test_cavaBarsAnimateWithAudio() {
            settings.draft = Object.assign({}, settings.original, {
                animations: true, widgetLayout: {cava: [0, 1000, 100]}
            });
            const tile = findChild(widgets, "widgetTile-cava");
            verify(tile?.visible);
            const lowBand = findChild(tile, "level0").children[0];
            const nextBand = findChild(tile, "level1").children[0];
            compare(lowBand.height, 4);

            const samples = Array(32).fill(0);
            samples[0] = 100;
            samples[1] = 50;
            widgets.levels = Catalog.spectrum(samples.join(";"));
            compare(lowBand.height, 4);
            tryCompare(lowBand, "height", 65);
            tryCompare(nextBand, "height", 34.5);

            widgets.levels = [];
            tryCompare(lowBand, "height", 4);
            tryCompare(nextBand, "height", 4);
        }

        function test_widgetCatalog() {
            for (const size of [65, 100, 150]) {
                const layout = {};
                for (const entry of Catalog.entries)
                    layout[entry[0]] = [size === 65 ? 0 : 1000, 1000, size];
                settings.draft = Object.assign({}, settings.original, {widgetLayout: layout});
                for (const [name] of Catalog.entries) {
                    const cell = findChild(widgets, "cell-" + name);
                    tryCompare(cell, "status", Loader.Ready);
                    verify(cell.visible && cell.width > 0 && cell.height > 0, name);
                    verify(cell.x >= 0 && cell.x + cell.width <= widgets.width, name);
                    verify(cell.y >= 0 && cell.y + cell.height <= widgets.height, name);
                }
            }
            const spin = findChild(widgets, "vinylDisc");
            verify(!!spin);
            for (const playing of [false, true, false]) {
                widgets.metrics = {cpu:24, playing:playing};
                for (const animations of [true, false]) {
                    settings.draft = Object.assign({}, settings.draft, {animations:animations});
                    tryCompare(spin, "spinning", playing && animations);
                    wait(18);
                }
            }
            widgets.metrics = {cpu:24};
            for (const n of [16, 32, 64]) {
                const levels = Catalog.spectrum(Array(n).fill(120).join(";") + ";");
                compare(levels.length, 32);
                verify(levels.every(value => value === 1));
            }
            compare(Catalog.spectrum("1;2;"), null);
            compare(Catalog.spectrum(Array(32).fill("bad").join(";")), null);
        }

        function test_widgetAppearanceChanges() {
            const cpu = findChild(widgets, "widgetFinish-cpu");
            const clock = findChild(widgets, "widgetFinish-digital");
            const face = findChild(widgets, "widgetFinish-analog");
            tryVerify(() => cpu?.visible && clock?.visible && face?.visible);
            compare(cpu.surface, Qt.color("#d4ece8"));
            compare(cpu.accent, Qt.color("#78efce"));
            compare(clock.surface, Qt.color("#3c354b"));
            verify(face.surfaceOpacity > 0);
            compare(face.radius, face.width / 2);
            verify(cpu.shadowed);
            verify(cpu.topTone !== cpu.bottomTone);
            settings.section = 19;
            settings.visible = true;
            const noGradient = findChild(settings, "widgetGradient0");
            const noShadow = findChild(settings, "widgetShadow0");
            verify(noGradient?.visible && noShadow?.visible);
            waitForRendering(settings);
            mouseClick(noGradient, noGradient.width / 2, noGradient.height / 2);
            mouseClick(noShadow, noShadow.width / 2, noShadow.height / 2);
            compare(settings.draft.widgetGradient, 0);
            compare(settings.draft.widgetShadow, 0);
            compare(cpu.topTone, cpu.bottomTone);
            verify(!cpu.shadowed);
            settings.section = 18;
            settings.styleWidgetIndex = Catalog.entries.findIndex(entry => entry[0] === "cpu");
            const accentField = findChild(settings, "widgetAccentInput");
            const backgroundField = findChild(settings, "widgetSurfaceInput");
            verify(accentField?.visible && backgroundField?.visible);
            waitForRendering(settings);
            mouseClick(backgroundField, backgroundField.width / 2, backgroundField.height / 2);
            keyClick(Qt.Key_A, Qt.ControlModifier);
            for (const character of "#656179")
                keyClick(character);
            compare(settings.draft.widgetStyles.cpu.surface, "#656179");
            compare(cpu.surface, Qt.color("#656179"));
            compare(cpu.accent, Qt.color("#78efce"));
        }
    }
}
