import QtQuick
import Quickshell
import "WorkspaceApps.js" as Apps

QtObject {
    property bool active: false
    readonly property var catalog: Apps.catalog(DesktopEntries.applications.values)
    readonly property var entries: active ? DesktopEntries.applications.values : []

    function iconUrl(name, fromDesktop) {
        if (!name) return "";
        if (fromDesktop && name.startsWith("/"))
            return "file://" + name.split("/").map(encodeURIComponent).join("/");
        return Quickshell.iconPath(name, true);
    }
    readonly property var icons: name => iconUrl(name, true)
    function workspaces(spaces, showIcons) {
        return Apps.collect(spaces, catalog, id => DesktopEntries.heuristicLookup(id),
                            showIcons ? iconUrl : null);
    }
}
