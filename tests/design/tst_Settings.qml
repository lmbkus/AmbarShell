import QtQuick
import QtTest
import "." as Ambar

Item {
    id: view
    width: 1366; height: 768
    Ambar.Settings {
        id: settings
        anchors.fill: parent
        defaults: ({animations: false, widgetLayout: {}})
        original: defaults
    }
    SignalSpy { id: gallery; target: settings; signalName: "wallpaperRequested" }
    SignalSpy { id: commit; target: settings; signalName: "commit" }
    TestCase {
        name: "Settings"
        when: windowShown
        function test_incompletePalette() {
            settings.stats = {theme: {fg: "#eeeeee"}, wallColors: {amber: "#80cccc"}};
            compare(settings.base.fg, "#eeeeee");
            compare(settings.base.amber, "#80cccc");
            for (const key of ["dim", "soft", "coral", "peach", "muted", "line"])
                verify(!!settings.base[key], "Missing " + key);
            settings.stats = {};
        }
        function test_navigation() {
            for (const width of [800, 1366, 1920]) {
                view.width = width;
                const card = findChild(settings, "settingsCard");
                const topLeft = card.mapToItem(settings, 0, 0);
                const bottomRight = card.mapToItem(settings, card.width, card.height);
                verify(topLeft.x >= 0 && topLeft.y >= 0);
                verify(bottomRight.x <= settings.width && bottomRight.y <= settings.height);
            }
            view.width = 1366;
            compare(settings.nav.length, 21);
            compare(settings.groups.length, 9);
            for (let i = 0; i < settings.groups.length; i++)
                compare(settings.matchingPage(i, "plugin"), -1);
            const title = findChild(settings, "sectionTitle");
            compare(title.font.weight, Font.DemiBold);
            compare(title.font.pixelSize, 23);
            const option = findChild(settings, "optionTitle-gtkMode");
            const choice = findChild(settings, "optionChoice-gtkMode0");
            compare(option.font.weight, Font.Normal);
            compare(option.font.pixelSize, 13);
            compare(choice.font.weight, Font.Normal);
            compare(choice.font.pixelSize, 11);
            for (const page of settings.nav) {
                settings.section = page;
                verify(settings.group[1].includes(page));
            }
            settings.section = 18;
            verify(!!findChild(settings, "widgetFontPicker"));
            settings.section = 0;
            const search = findChild(settings, "settingsSearch");
            keyClick(Qt.Key_F, Qt.ControlModifier);
            tryVerify(() => search.activeFocus);
            search.text = "encoding speed";
            verify(!findChild(settings, "group1").visible && findChild(settings, "group6").visible);
            keyClick(Qt.Key_Return);
            compare(settings.section, 6);
            compare(search.text, "");
            search.text = "blur";
            search.accepted();
            compare(settings.section, 4);
            search.text = "zzzz";
            search.accepted();
            compare(settings.section, 4);
            search.clear();
            settings.section = 0;
            const wallpapers = findChild(settings, "appearanceShortcut0");
            mouseClick(wallpapers);
            compare(gallery.count, 1);
            settings.setOption("animations", true);
            verify(!wallpapers.enabled);
            keyClick(Qt.Key_S, Qt.ControlModifier);
            compare(commit.count, 1);
            compare(commit.signalArguments[0][0].animations, true);
        }
    }
}
