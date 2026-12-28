pragma ComponentBehavior: Bound
import QtQuick

FocusScope {
    id: app
    property var entries: []
    required property var p
    property var prefs: ({})
    property var icons: name => name
    signal openEntry(var entry)
    signal dismiss()
    readonly property color accent: prefs.launcherTint && prefs.launcherTint !== "auto" ? prefs.launcherTint : p.amber
    readonly property string query: normalize(find.text.trim())
    readonly property var indexData: {
        const items = [];
        for (const entry of entries) {
            if (!entry?.name) continue;
            const name = normalize(entry.name);
            const fields = [entry.genericName, entry.id, ...Array.from(entry.keywords || []), ...Array.from(entry.categories || [])];
            items.push({entry: entry, name: name, haystack: [name, ...fields.map(value => normalize(value || ""))].join(" ")});
        }
        items.sort((a, b) => a.name.localeCompare(b.name));
        return items;
    }
    readonly property var results: {
        const terms = query.split(/\s+/);
        const primary = [], rest = [];
        for (const rec of indexData) {
            if (query && !terms.every(term => rec.haystack.includes(term))) continue;
            (rec.name.startsWith(query) ? primary : rest).push(rec.entry);
        }
        return primary.concat(rest);
    }
    function normalize(text) { return String(text ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    function select(index) {
        if (!results.length) return;
        list.currentIndex = Math.max(0, Math.min(results.length - 1, index));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }
    function resetSelection() {
        list.currentIndex = results.length ? 0 : -1;
        list.positionViewAtBeginning();
    }
    function activateSearch() {
        find.clear();
        resetSelection();
        find.forceActiveFocus();
    }
    function submit(index) { if (results[index]) openEntry(results[index]); }
    component Label: Text {
        font.family: "Clarity City"
        font.pixelSize: 16
        font.weight: Font.Medium
        color: app.p.fg
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    Rectangle {
        id: field
        width: parent.width
        height: 42; radius: 9
        color: app.p.panel
        NotchIcon {
            paletteData: app.p
            x: 13; width: 18; height: parent.height
            symbol: "search"; color: app.accent
        }
        Label {
            x: 43; height: parent.height
            visible: !find.text && !find.preeditText
            color: app.p.dim
            text: "Search applications"
        }
        TextInput {
            id: find
            objectName: "applicationSearch"
            focus: true
            x: 43; width: parent.width - x - 12; height: parent.height
            clip: true
            font.family: "Clarity City"; font.pixelSize: 16
            color: app.p.fg
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            selectionColor: app.accent; selectedTextColor: app.p.bg
            Accessible.name: "Search applications"
            Keys.onPressed: event => {
                if (inputMethodComposing) return;
                const key = event.key;
                if (key === Qt.Key_Return || key === Qt.Key_Enter) {
                    if (!event.isAutoRepeat) app.submit(list.currentIndex);
                }
                else if (key === Qt.Key_Escape) app.dismiss();
                else if (key === Qt.Key_Up) app.select(list.currentIndex - 1);
                else if (key === Qt.Key_Down) app.select(list.currentIndex + 1);
                else if (key === Qt.Key_PageUp) app.select(list.currentIndex - 6);
                else if (key === Qt.Key_PageDown) app.select(list.currentIndex + 6);
                else return;
                event.accepted = true;
            }
        }
    }
    ListView {
        id: list
        objectName: "applicationList"
        anchors.top: field.bottom
        anchors.topMargin: 10
        width: parent.width
        height: Math.max(0, parent.height - y)
        clip: true
        spacing: 4
        model: app.results
        reuseItems: true
        onModelChanged: if (app.visible) app.resetSelection()
        highlightMoveDuration: 0
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: result
            required property int index
            required property var modelData
            objectName: "application" + index
            width: list.width; height: 42; radius: 9
            color: ListView.isCurrentItem ? Qt.alpha(app.accent, 0.17)
                : hit.containsMouse ? app.p.panel : "transparent"
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            Accessible.onPressAction: app.submit(index)
            Image {
                id: logo
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28
                source: result.modelData.icon ? app.icons(result.modelData.icon) : ""
                sourceSize: Qt.size(48, 48)
                asynchronous: true
                fillMode: Image.PreserveAspectFit
            }
            NotchIcon {
                anchors.fill: logo
                paletteData: app.p
                symbol: "layout-dashboard"
                visible: logo.status !== Image.Ready
            }
            Label {
                x: 52; width: parent.width - x - 12; height: parent.height
                text: result.modelData.name
            }
            NotchHit { id: hit; onClicked: app.submit(result.index) }
        }
    }
    Label {
        anchors.centerIn: list
        visible: !list.count
        color: app.p.dim
        text: "No applications found"
    }
}
