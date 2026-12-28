pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "Motion.js" as Motion
import "TestSchema.js" as Schema

Item {
    id: scene
    width: 1280; height: 768
    Settings {
        id: settings
        anchors.fill: parent
        defaults: Schema.defaults
        original: Object.assign({}, Schema.defaults, {animations:false, lockSize:240})
    }
    SignalSpy { id: saves; target: settings; signalName: "commit" }
    Component {
        id: slider
        LevelControl { p: settings.surface }
    }
    Component {
        id: carousel
        Carousel { width: 700; height: 230; items: [{},{},{},{},{}] }
    }
    TestCase {
        name: "Controls"
        when: windowShown
        function init() {
            settings.discard();
            settings.section = 20;
            saves.clear();
            wait(22);
        }
        function find(name) {
            const item = findChild(settings,name);
            verify(!!item,name);
            return item;
        }
        function test_schema() {
            const keys = [];
            compare(settings.nav.length,settings.pages.length);
            compare(new Set(settings.nav).size,settings.pages.length);
            const groups = settings.choices;
            for (let i = 0; i < groups.length; ++i) {
                settings.section = i;
                wait(1);
                for (const row of groups[i]) {
                    const key = row[0];
                    verify(!keys.includes(key),"Duplicate: " + key);
                    keys.push(key);
                    verify(key in Schema.options,key);
                    const items = row[3] || [true,false];
                    if (row[3]) compare(items.length, row[4].length);
                    for (const value of items) verify(Schema.options[key].includes(value),key+" "+value);
                    for (const value of Schema.options[key]) verify(items.includes(value),key+" "+value);
                    const title = find("optionTitle-"+key);
                    verify(title.visible && title.width > 0 && !title.truncated,key);
                    const bottom = title.mapToItem(find("settingsCard"),0,title.height+22).y;
                    verify(bottom <= 571, key+" overlaps the footer");
                }
            }
            verify(keys.length > 45);
        }
        function test_workspaceOptions() {
            const preview = find("workspacePreview");
            compare(settings.matchingPage(1,"workspace icons"),20);
            compare(settings.matchingPage(1,"active workspace"),20);
            compare(settings.matchingPage(1,"iconos"),20);
            compare(settings.matchingPage(3,"stack hours"),18);
            compare(settings.matchingPage(7,"default layout"),17);
            const label = findChild(preview,"focusedApplication");
            compare(label.text,"Browser");
            verify(label.visible);
            mouseClick(find("switch_notchApp"));
            verify(!settings.draft.notchApp && !label.visible);
            const toggle = find("switch_workspaceIcons");
            verify(toggle.visible);
            mouseClick(toggle);
            compare(settings.draft.workspaceIcons,false);
            verify(findChild(preview,"spaceDot1").visible);
            for (let i=0;i<4;++i) {
                mouseClick(find("workspaceIndicator"+i));
                compare(preview.style,["frame","line","pill","dot"][i]);
            }
            mouseClick(findChild(preview,"space7"));
            compare(preview.current,7);
            settings.save();
            compare(saves.count,1);
            compare(saves.signalArguments[0][0].workspaceIcons,false);
            compare(saves.signalArguments[0][0].notchApp,false);
            compare(saves.signalArguments[0][0].workspaceIndicator,"dot");
            settings.discard();
            verify(!settings.dirty && settings.draft.workspaceIcons);
            settings.setOption("workspaceIcons",false);
            settings.resetEditable();
            compare(settings.draft.lockSize,240);
            compare(settings.draft.workspaceIcons,true);
        }
        function test_levelTrack() {
            for (const vertical of [false,true]) {
                for (const details of [false,true]) {
                    const control = createTemporaryObject(slider,scene,{
                        width: vertical ? 42 : 236, height: vertical ? 186 : 36,
                        orientation: vertical ? Qt.Vertical : Qt.Horizontal, showDetails:details,
                        minimum: vertical ? 3 : 0
                    });
                    verify(control);
                    const track = findChild(control,"levelTrack");
                    waitForRendering(control);
                    for (const fraction of [1,0,0.5,0.25,0.75]) {
                        const location = track.mapToItem(control,track.width*(vertical?0.5:fraction),
                            track.height*(vertical?1-fraction:0.5));
                        mouseClick(control, location.x, location.y);
                        fuzzyCompare(control.value,control.from+(control.to-control.from)*fraction,1);
                    }
                    control.visible = false;
                }
            }
        }
        function test_speeds() {
            compare(Motion.workspaceDuration({spaces:"pan", windows:"off"}),320);
            compare(Motion.workspaceDuration({animations:false}),0);
            compare(Motion.lockDuration({motion:0,lockMotion:650}),0);
            compare(Motion.lockDuration({animations:false,lockMotion:440}),0);
            for (const motion of [220,360,520]) {
                verify(Motion.wallDuration({motion,wallMotion:780}) > Motion.wallDuration({motion,wallMotion:400}));
                compare(Motion.wallDuration({motion,wallMotion:0}),0);
            }
            for (const size of [[640,480],[800,600],[1024,768],[1920,1080]]) {
                const fit = [35,41,50].map(width => Motion.edgeScale(size[0],size[1]-61,width));
                verify(fit[0]<fit[1] && fit[1]<fit[2]);
                verify(fit[2]*416 <= size[1]-61);
            }
        }
        function test_galleryContinuous() {
            const gallery = createTemporaryObject(carousel,scene);
            gallery.selected = 1;
            gallery.moveFrom(0,1);
            const first = gallery.cursor;
            gallery.selected = 2;
            gallery.moveFrom(gallery.offset,1);
            fuzzyCompare(gallery.cursor,first,0.01);
            tryCompare(gallery,"offset",0);
            gallery.selected = 0;
            gallery.moveFrom(0,1);
            compare(gallery.cursor,-1);
            gallery.speed = 0;
            compare(gallery.cursor,0);
        }
    }
}
