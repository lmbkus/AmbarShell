import QtQuick
import Quickshell

Apps {
    entries: DesktopEntries.applications.values
    icons: name => name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, "application-x-executable")
    onOpenEntry: entry => {
        try {
            if (entry.runInTerminal && entry.command.length) {
                const argv = ["kitty"];
                if (entry.workingDirectory) argv.push("--directory",entry.workingDirectory);
                Quickshell.execDetached(argv.concat(["--"],Array.from(entry.command)));
            } else entry.execute();
            dismiss();
        } catch (e) {
            fallback();
        }
    }
}
