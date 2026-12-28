pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "WorkspaceApps.js" as Apps

Item {
    width: 1366; height: 768
    Surface {
        id: bar
        width: 1366; height: 768
        stats: ({user: "demo", host: "ambar", link: "wifi", pct: 80, light: 65})
    }
    SignalSpy { id: focusRequest; target: bar; signalName: "workspace" }

    TestCase {
        name: "Workspaces"
        when: windowShown

        function init() {
            bar.prefs = {animations:false};
            bar.open(-1);
            bar.width = 1366;
            bar.current = 1;
            bar.levels = [];
            bar.song = "";
            bar.playing = false;
            bar.osd = "";
            bar.workspaceApps = {};
            bar.stats = {user: "demo", host: "ambar", link: "wifi", pct: 83, light: 65};
            mouseMove(bar, 8, 300);
            focusRequest.clear();
        }
        function get(name) {
            const obj = findChild(bar, name);
            verify(!!obj, name);
            return obj;
        }
        function test_resolve() {
            const index = Apps.catalog([
                {name:"Code", id:"com.example.Editor.desktop", startupClass:"Code-OSS", icon:"code"},
                {name:"Files", id:"org.kde.dolphin", icon:"filemanager"},
                {name:"Missing", id:"missing", icon:"not-in-theme"}
            ]);
            const lookup = id => null;
            const path = name => ["code", "filemanager", "terminal"].includes(name) ? "theme:" + name : "";
            const first = {wayland:{appId:"unregistered"},lastIpcObject:{class:"CODE-oss"},activated:true};
            const second = {lastIpcObject:{initialClass:"Dolphin.desktop"},address:"0x34"};
            const ws = {id:3, toplevels:{values:[first,second]},lastIpcObject:{lastwindow:"0x34"}};
            function result() { return Apps.collect([ws],index,lookup,path)[3]; }
            compare(result().name,"Code");
            compare(result().icon,"theme:code");
            compare(result().apps.length,2);
            ws.toplevels.values.push(second);
            compare(result().apps.length,2);
            first.activated = false;
            compare(result().name,"Files");
            compare(result().icon,"theme:filemanager");
            first.activated = true;
            first.lastIpcObject = {class:"missing"};
            compare(result().name,"Missing");
            compare(result().icon,"theme:filemanager");
            first.wayland.appId = "terminal";
            compare(result().icon,"theme:terminal");
            compare(Apps.collect([ws],index,lookup,null)[3].icon,"");
            first.wayland.appId = "com.example.Editor.desktop";
            compare(result().name,"Code");
            ws.toplevels.values = [{}];
            compare(result().icon,"");
            ws.toplevels.values = [];
            verify(!result());
        }
        function test_applicationCaption() {
            const notch = get("notch"), identity = get("notchIdentity");
            const rail = get("workspaces"), label = get("focusedApplication");
            const strip = get("workspaceStrip");
            const restingWidth = notch.width;
            compare(identity.text,"demo@ambar");
            verify(!label.visible);
            bar.workspaceApps = {1:{name:"Foot"},2:{name:"Visual Studio Code"},3:{name:"Long application name ".repeat(20)}};
            const railWidth = rail.width;
            for (const current of [1,2,3]) {
                bar.current = current;
                compare(label.text,bar.workspaceApps[current].name);
                compare(identity.text,"demo@ambar");
                compare(notch.width,restingWidth);
                compare(rail.width,railWidth);
                verify(label.visible && label.mapToItem(rail,0,0).x > strip.x + strip.width);
                verify(label.mapToItem(rail,label.width,0).x < rail.width);
            }
            verify(label.truncated || label.width < label.implicitWidth);
            mouseMove(get("space1"),9,18);
            compare(label.text,bar.workspaceApps[3].name);
            bar.current = 4;
            compare(label.text,"Desktop");
            compare(rail.width,railWidth);
            bar.song = "Song";
            bar.playing = true;
            compare(identity.text,"Song");
            mouseMove(get("headerHit"), 12, 14);
            tryCompare(get("headerHit"), "containsMouse", true);
            compare(identity.text, "Song");
            mouseMove(bar, 10, 100);
            bar.prefs = {animations:false, track:false, workspaceIcons:false};
            verify(label.visible);
            bar.prefs = {animations:false, track:false, notchApp:false};
            compare(identity.text,"demo@ambar");
            verify(!label.visible);
            bar.prefs = {animations:false, track:false, notchApp:false, username:false};
            compare(notch.width,124);
            compare(identity.text,"Ambar");
            bar.stats = {recording:1};
            bar.osd = "Recording";
            waitForRendering(bar);
            verify(get("recordBadge").visible && get("statusBadge").visible);
            verify(notch.width <= 264);
            bar.open(8);
            compare(notch.width,96);
            bar.open(9);
            compare(notch.width,264);
        }
        function test_notchSpectrum() {
            const header = get("headerHit"), caption = get("notchIdentity");
            const spectrum = get("notchSpectrum");
            verify(!spectrum.visible);
            bar.playing = true;
            bar.song = "Test";
            const baseline = get("notch").width;
            mouseMove(header, 15, 14);
            tryCompare(header, "containsMouse", true);
            verify(spectrum.visible);
            for (const prefs of [{pulse:false}, {economy:true}, {animations:false}, {pulse:true}]) {
                bar.prefs = prefs;
                for (const peak of [0,6,12,19,31]) {
                    const bins = Array(32).fill(0);
                    bins[peak] = 1;
                    bar.levels = bins;
                    const active = [0,6,12,19,31].indexOf(peak);
                    for (let i=0; i<5; ++i)
                        tryCompare(get("notchBand"+i),"height",i === active ? 18 : 3);
                    compare(caption.text, "Test");
                    compare(get("notch").width, baseline);
                }
            }
            bar.levels = [];
            tryCompare(get("notchBand4"), "height", 3);
            bar.song = "";
            verify(spectrum.visible && caption.text !== "demo@ambar");
            bar.prefs = {track:false};
            verify(!spectrum.visible);
            bar.prefs = {track:true};
            bar.playing = false;
            compare(caption.text, "demo@ambar");
            verify(!spectrum.visible);
        }
        function test_centeredWorkspaceIcons() {
            const icon = Qt.resolvedUrl("../bridge.webp");
            bar.current = 2;
            bar.workspaceApps = {2:{name:"Foot",icon}, 3:{name:"Files"}};
            const highlight = get("workspaceHighlight");
            tryCompare(get("spaceIcon2"), "status", Image.Ready);
            for (const screenWidth of [640,800,1024,1366,1600,1920,3840]) {
                bar.width = screenWidth;
                for (const current of [2,3]) {
                    bar.current = current;
                    const marker = get(current === 2 ? "spaceIcon2" : "spaceFallback3");
                    for (const reveal of [0,0.24,0.5,0.83,1]) {
                        bar.reveal = reveal;
                        const centre = marker.mapToItem(highlight, marker.width/2, marker.height/2);
                        fuzzyCompare(centre.x,highlight.width/2,0.01);
                        fuzzyCompare(centre.y,highlight.height/2,0.01);
                    }
                    bar.reveal = 0;
                }
            }
        }
        function test_iconsAndIndicators() {
            const marker = get("spaceIcon2"), fallback = get("spaceFallback2");
            bar.workspaceApps = {1:{name:"Terminal"}, 2:{name:"Files",icon:Qt.resolvedUrl("../bridge.webp")}};
            tryCompare(marker,"status",Image.Ready);
            verify(marker.visible && !fallback.visible && get("spaceFallback1").visible);
            verify(get("spaceDot3").visible);
            const shape = get("workspaceHighlight");
            for (const style of ["frame","line","pill","dot"]) {
                bar.prefs = {animations:false,workspaceIcons:false,workspaceIndicator:style};
                compare(marker.source.toString(),"");
                verify(!marker.visible && !fallback.visible && get("spaceDot2").visible);
                verify(get("spaceDot2").width > get("spaceDot3").width);
                compare(shape.height,style === "dot" ? 4 : style === "line" ? 3 : 24);
                compare(shape.border.width,style === "frame" ? 1 : 0);
                for (const current of [1,5,9]) {
                    bar.current = current;
                    const active = get("space"+current);
                    fuzzyCompare(active.mapToItem(shape, active.width/2, 0).x,shape.width/2,0.01);
                }
            }
            bar.prefs = {animations:false, workspaceIcons:true};
            tryCompare(marker,"status",Image.Ready);
            bar.workspaceApps = {};
            verify(get("spaceDot2").visible);
            compare(marker.source.toString(),"");
        }
        function test_multipleApps() {
            bar.workspaceApps = {2:{name:"Editor",apps:[{name:"Editor"},{name:"Terminal"}]}};
            const info = get("spaceDetails");
            mouseMove(get("space2"),9,18);
            tryCompare(info,"active",true);
            verify(get("spaceFallbackDetail1").visible);
            verify(info.x >= 0 && info.x + info.width <= get("workspaces").width);
            bar.prefs = {workspaceIcons:false,animations:false};
            verify(!info.active);
            bar.open(0);
            bar.prefs = {animations:false};
            wait(290);
            verify(!info.active);
        }
        function test_scroll() {
            const rail = get("workspaces");
            rail.scroll(0);
            rail.scroll(30);
            rail.scroll(60);
            compare(focusRequest.count,0);
            rail.scroll(30);
            compare(focusRequest.signalArguments[0][0],9);
            bar.current = 9;
            rail.scroll(-120);
            compare(focusRequest.signalArguments[1][0],1);
        }
        function test_geometry() {
            bar.workspaceApps = {9:{name:"A".repeat(100)}};
            bar.current = 9;
            const west = get("workspaces"), east = get("indicators"), notch = get("notch");
            for (const width of [640,800,1024,1152,1280,1366,1920,2560,3840]) {
                bar.width = width;
                for (const style of ["frame","line","pill","dot"]) {
                    bar.prefs = {animations:false, hour12:true, seconds:true, workspaceIndicator:style};
                    for (const page of [-1,0,7,8,9]) {
                        bar.open(page);
                        verify(west.visible && east.visible,width + " / " + page);
                        verify(west.x + west.width <= notch.x - 18);
                        verify(east.x >= notch.x + notch.width + 18);
                        verify(get("space9").visible);
                        if (width >= 1024) compare(west.compact.count,9);
                        compare(notch.x + notch.width/2, width/2);
                    }
                }
            }
        }
    }
}
