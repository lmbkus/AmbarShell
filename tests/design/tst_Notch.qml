import QtQuick
import QtTest
import "." as Ambar

Item {
    width: 1366; height: 768
    Ambar.Surface {
        id: bar
        width: 1366; height: 436
        prefs: ({animations: false})
        volume: 73
        stats: ({user: "demo", host: "ambar", link: "wifi", pct: 90, light: 41,
                 cpu: 12, total: "8 GiB", ram: "4 GiB", diskPercent: 58})
        appEntries: [{name: "Terminal"}, {name: "Calculator"}]
    }
    SignalSpy { id: actions; target: bar; signalName: "invoke" }
    SignalSpy { id: entries; target: bar; signalName: "appRequested" }
    SignalSpy { id: settings; target: bar; signalName: "settingsRequested" }
    SignalSpy { id: grab; target: bar; signalName: "panelOpenChanged" }
    SignalSpy { id: drawer; target: bar; signalName: "drawerRequested" }

    TestCase {
        name: "Notch"
        when: windowShown
        function child(name) {
            const item = findChild(bar, name);
            verify(!!item, "Missing " + name);
            return item;
        }
        function inside(name) {
            const item = child(name), notch = child("notch");
            verify(item.visible, name);
            const a = item.mapToItem(notch, 0, 0);
            const b = item.mapToItem(notch, item.width, item.height);
            verify(a.x >= -0.5 && a.y >= -0.5 && b.x <= notch.width + 0.5 && b.y <= notch.height + 0.5,
                   name + " outside the notch at " + bar.width + " (" + a + " to " + b
                   + ", notch " + notch.width + "×" + notch.height + ")");
        }
        function init() {
            bar.prefs = {animations: false};
            bar.width = 1366;
            bar.height = 436;
            bar.open(-1);
            bar.current = 1;
            bar.appEntries = [{name: "Terminal"}, {name: "Calculator"}];
            bar.stats = Object.assign({}, bar.stats, {recording: 0});
            actions.clear();
            entries.clear();
            settings.clear();
            drawer.clear();
        }
        function test_geometry() {
            const n = child("notch"), west = child("workspaces"), east = child("indicators");
            for (const width of [640, 800, 1024, 1152, 1280, 1366, 1920]) {
                bar.width = width;
                for (const page of [-1, 0, 7, 8, 9]) {
                    bar.open(page);
                    compare(n.y, 0);
                    verify(Math.abs(n.x * 2 + n.width - width) < 1);
                    verify(bar.hitBottom <= bar.height && child("notchViewport").clip);
                    if (west.visible) verify(west.x + west.width <= n.x - 10, "Left bar at " + width);
                    if (east.visible) verify(east.x >= n.x + n.width + 10, "Right bar at " + width);
                    compare(child("notchIdentity").visible, page === -1);
                    if (page === 0) {
                        for (const key of ["notchOverview", "calendarContent", "playerContent",
                                           "notchVolume", "notchBrightness", "overviewActions"])
                            inside(key);
                    } else if (page === 7) {
                        inside("applicationSearch");
                        inside("applicationList");
                    } else if (page > 7) {
                        compare(n.height, 40);
                        verify(!child("notchViewport").visible);
                        inside(page === 8 ? "recordMenu" : "powerMenu");
                    }
                }
            }
            bar.height = 320;
            bar.open(0);
            inside("notchOverview");
            verify(bar.hitBottom <= 320);
        }
        function test_idleNotch() {
            const notch = child("notch"), label = child("notchIdentity");
            bar.prefs = {animations: false, username: false};
            bar.workspaceApps = {};
            compare(label.text, "Ambar");
            compare(label.font.pixelSize, 14);
            compare(notch.width, 124);
            waitForRendering(bar);
            inside("notchIdentity");

            const header = child("notchHeader");
            function hasOrbit(item) {
                return item.symbol === "orbit" || Array.from(item.children).some(hasOrbit);
            }
            verify(!hasOrbit(header));
            bar.workspaceApps = {1: {name: "A very long workspace application name"}};
            compare(label.text, "Ambar");
            compare(notch.width, 124);
            inside("notchIdentity");
        }
        function test_bar() {
            bar.now = new Date(2026, 11, 25, 22, 7, 6);
            const clock = child("barClock"), picker = child("layoutPicker");
            const west = child("workspaces");
            bar.open(0);
            for (const width of [640, 800, 1024, 1152, 1280, 1366, 1920]) {
                bar.width = width;
                bar.current = 9;
                wait(25);
                verify(clock.visible);
                verify(west.visible, "Workspaces at " + width);
                compare(clock.text, "22:07");
                const right = clock.mapToItem(bar, clock.width, 0).x;
                verify(right <= width - 10 && right >= width - 36, "Right aligned at " + width);
                const active = child("space9"), button = child("layoutSwitch");
                verify(active.visible && active.width >= 19);
                if (width >= 1024) compare(west.compact.count, 9);
                const pos = button.mapToItem(bar, button.width / 2, button.height / 2);
                verify(pos.x > width / 2 && pos.x < right - clock.width);
                compare(pos.y, 24);
                const westWidth = west.width;
                bar.open(-1);
                verify(west.width >= westWidth);
                verify(button.mapToItem(bar, button.width / 2, 0).x > width / 2);
                bar.open(0);
                bar.layoutExpanded = true;
                verify(picker.x >= child("notch").x + child("notch").width);
                verify(picker.x + picker.width <= width);
                compare(picker.width, picker.height);
                bar.closeLayouts();
            }
            bar.prefs = {animations: false, hour12: true, seconds: true};
            compare(clock.text, "10:07:06 PM");
        }
        function test_layoutMenu() {
            bar.width = 1024;
            wait(30);
            const button = child("layoutSwitch"), popup = child("layoutPicker");
            mouseMove(button, 12, 12);
            tryVerify(() => popup.visible);
            for (const name of ["grid", "master", "dwindle", "monocle"]) {
                mouseClick(button);
                const cell = child("layoutOption-" + name), icon = child("layoutIcon-" + name);
                compare(icon.x * 2 + icon.width, cell.width);
                compare(icon.y * 2 + icon.height, cell.height);
                mouseMove(cell, 12, 12);
                wait(225);
                verify(popup.visible);
                mouseClick(cell);
                compare(Array.from(actions.signalArguments[actions.count - 1]), ["layout", name]);
                verify(!popup.visible);
            }
            mouseMove(bar, 100, 36);
        }
        function test_notificationAccess() {
            const network = child("networkIndicator");
            verify(network.visible);
            verify(findChild(bar, "notificationIndicator") === null);
            mouseClick(network);
            compare(drawer.count, 1);
            mouseClick(network, network.width / 2, network.height / 2, Qt.RightButton);
            compare(drawer.count, 1);
            compare(Array.from(actions.signalArguments[0]), ["privacy", ""]);
        }
        function test_power() {
            bar.prefs = {animations: true, notchEffect: "fold"};
            bar.open(0);
            tryVerify(() => bar.reveal === 1 && !bar.inMotion);
            mouseClick(child("powerButton"));
            compare(bar.page, 9);
            tryVerify(() => bar.reveal === 0 && !bar.inMotion);
            verify(!child("notchViewport").visible);
            compare(child("notchHeader").opacity, 1);
            inside("powerMenu");
            inside("powerAction3");
            mouseClick(child("powerAction3"));
            inside("confirmPower");
            compare(actions.count, 0);
            keyClick(Qt.Key_Escape);
            verify(!bar.confirmPower);
            compare(bar.page, 9);
            keyClick(Qt.Key_Escape);
            compare(bar.page, -1);
            bar.togglePower(1);
            compare(bar.powerChoice, 1);
            keyClick(Qt.Key_Right);
            compare(bar.powerChoice, 2);
            keyClick(Qt.Key_Return);
            compare(actions.count, 0);
            inside("confirmPower");
            keyClick(Qt.Key_Return);
            compare(Array.from(actions.signalArguments[0]), ["session-confirm", "reboot"]);
            compare(bar.page, -1);
        }
        function test_recordingCorners() {
            bar.width = 1024;
            const n = child("notch");
            for (const state of [0, 1, 0]) {
                bar.stats = Object.assign({}, bar.stats, {recording: state});
                wait(35);
                const shot = grabImage(bar);
                const x = Math.round(n.x);
                for (let y = 1; y <= 10; ++y) {
                    const fill = shot.pixel(x + 3, y);
                    compare(shot.pixel(x, y), fill);
                    compare(shot.pixel(x + n.width - 1, y), fill);
                }
            }
        }
        function test_recording() {
            bar.open(8);
            compare(child("notch").width, 96);
            mouseClick(child("recordHit"));
            compare(bar.page, -1);
            compare(Array.from(actions.signalArguments[0]), ["record", "screen-audio"]);
            bar.open(8);
            mouseClick(child("recordHit"), 12, 12, Qt.RightButton);
            compare(Array.from(actions.signalArguments[1]), ["record", "region-audio"]);
            bar.stats = Object.assign({}, bar.stats, {recording: 1});
            verify(child("recordBadge").visible);
            bar.open(8);
            keyClick(Qt.Key_Return);
            compare(Array.from(actions.signalArguments[2]), ["record-stop", ""]);
            compare(actions.count, 3);
        }
        function test_launcher() {
            bar.open(9);
            grab.clear();
            bar.open(7);
            compare(grab.count, 0);
            verify(bar.panelOpen && bar.launcher);
            let search = child("applicationSearch");
            tryVerify(() => search.activeFocus);
            keyClick(Qt.Key_T);
            compare(search.text, "t");
            keyClick(Qt.Key_E);
            compare(child("applicationList").count, 1);
            keyClick(Qt.Key_Return);
            compare(entries.signalArguments[0][0].name, "Terminal");
            keyClick(Qt.Key_Escape);
            compare(bar.page, -1);
            bar.open(8);
            bar.open(7);
            compare(child("applicationSearch").text, "");
        }
        function test_launcherReopen() {
            bar.prefs = {animations: true, notchEffect: "spring", pageEffect: "zoom"};
            bar.appEntries = [];
            bar.open(0);
            wait(70);
            bar.open(9);
            bar.toggle(7);
            const search = child("applicationSearch"), list = child("applicationList");
            keyClick(Qt.Key_A);
            compare(search.text, "a");
            bar.appEntries = [{name: "Ámbar"}, {name: "Terminal", keywords: ["Consola"]}];
            compare(list.count, 2);
            keyClick(Qt.Key_Down);
            compare(list.currentIndex, 1);
            search.text = "no matches";
            compare(list.count, 0);
            keyClick(Qt.Key_Return);
            compare(entries.count, 0);
            search.text = "ambar";
            compare(list.currentIndex, 0);
            keyClick(Qt.Key_Return);
            compare(entries.signalArguments[0][0].name, "Ámbar");
            bar.toggle(7);
            compare(bar.page, -1);
            bar.toggle(7);
            compare(search.text, "");
            verify(search.activeFocus);
            compare(list.currentIndex, 0);
            keyClick(Qt.Key_Escape);
        }
        function test_dashboard() {
            bar.toggle(0);
            compare(bar.page, 0);
            inside("playerContent");
            inside("calendarContent");
            bar.toggle(0);
            compare(bar.page, -1);
            bar.open(0);
            inside("weatherSettings");
            mouseClick(child("weatherSettings"));
            compare(settings.signalArguments[0][0], 16);
            bar.open(0);
            compare(bar.page, 0);
            mouseClick(child("settingsButton"));
            compare(settings.signalArguments[1][0], 0);
        }
        function test_smoothClose() {
            bar.prefs = {animations: true, motion: 220, notchEffect: "spring"};
            bar.width = 1024;
            const n = child("notch"), west = child("workspaces"), east = child("indicators");
            verify(child("networkIndicator").visible);
            for (const page of [0, 7]) {
                bar.open(page);
                tryVerify(() => bar.reveal === 1 && !bar.inMotion);
                const left = west.width, right = east.x;
                let width = n.width, height = n.height;
                bar.open(-1);
                verify(!bar.panelOpen && bar.panelRaised);
                for (let i = 0; i < 80 && bar.panelRaised; ++i) {
                    wait(10);
                    verify(n.width <= width && n.height <= height);
                    verify(Math.abs(n.x + n.width / 2 - bar.width / 2) < 0.01);
                    verify(west.width >= left && east.x <= right);
                    verify(west.x + west.width < n.x - 18);
                    verify(east.x > n.x + n.width + 18);
                    width = n.width;
                    height = n.height;
                }
                verify(!bar.panelRaised);
                compare(n.height, 40);
                compare(bar.reveal, 0);
            }
        }
        function test_interruptedAnimation() {
            bar.prefs = {animations: true, notchEffect: "fold", pageEffect: "glide"};
            bar.open(0);
            wait(70);
            bar.open(8);
            wait(30);
            bar.open(9);
            grab.clear();
            bar.open(7);
            tryVerify(() => bar.reveal === 1 && !bar.inMotion);
            tryCompare(bar, "paneProgress", 1, 1000);
            compare(grab.count, 0);
            inside("applicationSearch");
            bar.open(0);
            wait(60);
            bar.open(8);
            tryVerify(() => bar.reveal === 0 && !bar.inMotion);
            inside("recordMenu");
            compare(child("notch").height, 40);
            verify(!child("notchViewport").visible);
        }
    }
}
