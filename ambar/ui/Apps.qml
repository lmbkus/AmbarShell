pragma ComponentBehavior: Bound
import QtQuick
import "Motion.js" as Motion

FocusScope {
    id: app
    property var entries: []
    property var p: ({bg:"#1d1010",fg:"#f9e7e7",amber:"#f8808a",panel:"#321d1d"})
    property var prefs: ({})
    property var icons: name => name
    signal openEntry(var entry)
    signal dismiss()
    signal fallback()
    property int tab: 0
    property bool ready: false
    readonly property int pace: prefs.launcherMotion === "off" ? 0 : Motion.duration(prefs,315,226)
    readonly property color accent: prefs.launcherTint && prefs.launcherTint !== "auto" ? prefs.launcherTint : p.amber
    readonly property color faint: Qt.alpha(p.fg,0.65)
    readonly property var tabs: [["All", ""],["Internet","Network"],["Media","AudioVideo"],["Graphics","Graphics"],["Office","Office"],["Tools","Utility|System|Development|Settings"],["Games","Game"]]
    readonly property string query: normalize(find.text.trim())
    readonly property var indexData: {
        const items=[];
        for (const entry of entries) {
            if (!entry || !entry.name) continue;
            const name=normalize(entry.name);
            items.push({entry:entry, name:name, haystack:[name, normalize(entry.genericName || ""), normalize(Array.from(entry.keywords || []).join(" ")), normalize(entry.id || "")].join(" ")});
        }
        items.sort((a,b)=>a.name.localeCompare(b.name));
        return items;
    }
    readonly property var results: {
        const keys=tabs[tab][1].split("|"), terms=query.split(/\s+/);
        const primary=[], rest=[];
        for (const rec of indexData) {
            if (tab && !keys.some(k=>(rec.entry.categories || []).includes(k))) continue;
            if (query && !terms.every(q=>rec.haystack.includes(q))) continue;
            (rec.name.startsWith(query) ? primary : rest).push(rec.entry);
        }
        return primary.concat(rest);
    }
    function normalize(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,""); }
    function select(i) {
        if (!results.length) return;
        grid.currentIndex = Math.max(0, Math.min(results.length-1,i));
        grid.positionViewAtIndex(grid.currentIndex,GridView.Contain);
    }
    function activateSearch() { find.forceActiveFocus(); }
    function submit(i) { if (results[i]) openEntry(results[i]); }
    onResultsChanged: {
        if (!ready) return;
        grid.currentIndex = results.length ? 0 : -1;
        grid.positionViewAtBeginning();
        if (pace) filterIn.restart();
    }
    Component.onCompleted: { ready = true; find.forceActiveFocus(); }
    component Label: Text {
        font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium
        color: app.p.fg; textFormat: Text.PlainText; elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component Hit: MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true
    }
    Rectangle { anchors.fill: parent; color: "#62000000" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: app.dismiss() }
    Rectangle {
        id: card
        objectName: "appsCard"
        anchors.centerIn: parent
        width: 666; height: 500; radius: 26
        opacity: app.ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: app.pace; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
        anchors.verticalCenterOffset: 12+(app.prefs.launcherMotion==="rise" ? (1-opacity)*30 : 0)
        scale: Math.min(1,(app.width-24)/width,(app.height-68)/height)
        color: app.p.bg; border.width: 1; border.color: Qt.alpha(app.p.fg,0.13)
        MouseArea { anchors.fill: parent; onClicked: find.forceActiveFocus() }
        Rectangle {
            x: 22; y: 22; width: 622; height: 52; radius: 16
            color: Qt.alpha(app.p.fg,0.06); border.width: 1; border.color: Qt.alpha(app.accent,0.26)
            SettingsIcon { kind: 12; strokeColor: app.accent; x: 16; y: 14; width: 24; height: width }
            Label { x: 54; height: 52; visible: find.text.length===0 && !find.preeditText; text: "Search applications"; color: app.faint; font.pixelSize: 16 }
            TextInput {
                id: find; objectName: "applicationSearch"
                x: 54; width: 508; height: 52; focus: true; clip: true
                font.family: "Inter"; font.pixelSize: 16; color: app.p.fg
                verticalAlignment: TextInput.AlignVCenter; selectByMouse: true
                selectionColor: app.accent; selectedTextColor: app.p.bg
                Keys.onPressed: event => {
                    if (inputMethodComposing) return;
                    const k=event.key, i=grid.currentIndex, step = (event.modifiers & Qt.ShiftModifier) ? -1 : 1;
                    if (k===Qt.Key_Return || k===Qt.Key_Enter) app.submit(i);
                    else if (k===Qt.Key_Escape) app.dismiss();
                    else if (k===Qt.Key_Left && !event.modifiers) app.select(i-1);
                    else if (k===Qt.Key_Right && !event.modifiers) app.select(i+1);
                    else if (k===Qt.Key_Up) app.select(i-5);
                    else if (k===Qt.Key_Down) app.select(i+5);
                    else if (k===Qt.Key_PageDown) app.select(i+15);
                    else if (k===Qt.Key_PageUp) app.select(i-15);
                    else if (k===Qt.Key_Tab || k===Qt.Key_Backtab) app.tab=(app.tab+step+app.tabs.length)%app.tabs.length;
                    else return;
                    event.accepted = true;
                }
            }
            Rectangle {
                x: 575; y: 11; width: 34; height: 30; radius: 10
                color: closeHit.containsMouse ? Qt.alpha(app.accent,0.12) : "transparent"
                SettingsIcon { kind: 11; anchors.centerIn: parent; width: 18; height: 18; strokeColor: app.faint }
                Hit { id: closeHit; onClicked: if (find.text) find.clear(); else app.dismiss() }
            }
        }
        Row {
            x: 22; y: 89; spacing: 5
            Repeater {
                model: app.tabs
                Rectangle {
                    id: choice
                    required property int index
                    required property var modelData
                    objectName: "category"+index
                    readonly property bool chosen: app.tab===index
                    width: index===0 ? 55 : index===1 || index===3 ? 101 : 83
                    height: 32; radius: 11
                    color: chosen ? Qt.alpha(app.accent,0.15) : tabHit.containsMouse ? Qt.alpha(app.p.fg,0.06) : "transparent"
                    Behavior on color { ColorAnimation { duration: app.pace*0.66 } }
                    Label { anchors.centerIn: parent; text: choice.modelData[0]; color: choice.chosen ? app.accent : app.faint; font.weight: Font.DemiBold }
                    Hit { id: tabHit; onClicked: { app.tab = choice.index; find.forceActiveFocus(); } }
                }
            }
        }
        Item {
            x: 20; y: 136; width: 625; height: 303; clip: true
            GridView {
                id: grid
                objectName: "applicationGrid"
                anchors.fill: parent
                cellWidth: 125; cellHeight: 101
                boundsBehavior: Flickable.StopAtBounds
                model: app.results
                currentIndex: count ? 0 : -1
                cacheBuffer: 101
                keyNavigationEnabled: false
                highlightMoveDuration: Math.min(125,app.pace)
                highlightFollowsCurrentItem: true
                property real shown: 1
                opacity: 0.58+0.42*shown
                transform: Translate { y: (1-grid.shown)*9 }
                NumberAnimation { id: filterIn; target: grid; property: "shown"; from: 0; to: 1; duration: app.pace*0.74; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve }
                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool picked: grid.currentIndex === index
                    objectName: "application"+index
                    width: 125; height: 101
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3; radius: 16
                        color: tile.picked ? Qt.alpha(app.accent,0.12) : hot.containsMouse ? Qt.alpha(app.p.fg,0.06) : "transparent"
                        border.width: tile.picked ? 1 : 0; border.color: Qt.alpha(app.accent,0.32)
                        Behavior on color { ColorAnimation { duration: app.pace*0.55 } }
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 48; height: 48
                            scale: !app.pace ? 1 : hot.pressed ? 0.9 : hot.containsMouse ? 1.09 : 1
                            Behavior on scale { NumberAnimation { duration: app.pace*0.68; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.curve } }
                            Image {
                                id: logo; anchors.fill: parent
                                source: tile.modelData.icon ? app.icons(tile.modelData.icon) : ""
                                fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize: Qt.size(64,64); smooth: true
                            }
                            Rectangle {
                                visible: logo.status !== Image.Ready; anchors.fill: parent; radius: 15
                                color: Qt.alpha(app.accent,0.19)
                                Label { anchors.centerIn: parent; font.pixelSize: 21; color: app.accent; text: tile.modelData.name.charAt(0).toUpperCase() }
                            }
                        }
                        Label {
                            x: 6; width: parent.width-12; height: 24; y: 64; font.pixelSize: 12
                            color: tile.picked ? app.accent : app.p.fg
                            horizontalAlignment: Text.AlignHCenter; text: tile.modelData.name
                        }
                        Hit {
                            id: hot; onClicked: app.submit(tile.index)
                            onPositionChanged: m => { if (containsMouse) grid.currentIndex=tile.index; }
                        }
                    }
                }
            }
            Column {
                visible: !grid.count; anchors.centerIn: parent; spacing: 9
                SettingsIcon { anchors.horizontalCenter: parent.horizontalCenter; kind: 12; width: 34; height: 34; strokeColor: app.accent }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "No applications found"; font.pixelSize: 17 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Try another name or category"; color: app.faint }
            }
        }
        Rectangle {
            visible: grid.contentHeight > grid.height
            x: 651; y: 139+grid.visibleArea.yPosition*297
            width: 3; height: Math.max(12,grid.visibleArea.heightRatio*297); radius: 2; color: Qt.alpha(app.accent,0.44)
        }
        Rectangle { x: 24; y: 451; width: 618; height: 1; color: Qt.alpha(app.p.fg,0.1) }
        Label { x: 28; y: 453; height: 44; color: app.faint; font.pixelSize: 12; text: app.results.length+"   ·   Tab   Category      ↵   Open      Esc   Close" }
        Rectangle {
            x: 570; y: 459; width: 74; height: 30; radius: 10
            objectName: "openRofi"
            color: rofi.containsMouse ? Qt.alpha(app.p.fg,0.08) : "transparent"
            Label { anchors.centerIn: parent; text: "Rofi  ↗"; color: app.accent; font.pixelSize: 12 }
            Hit { id: rofi; onClicked: app.fallback() }
        }
    }
}
