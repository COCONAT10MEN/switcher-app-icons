import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services
import "updater"

// Keeps the Alt+Tab switcher patched so every window shows its app icon next
// to its name. Runs on every shell start; after a Caelestia update replaces
// the switcher files, it patches them again and restarts the shell once.
Scope {
    id: root

    readonly property string pluginDir: decodeURIComponent(Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "")).replace(/\/$/, "")

    // Restart the shell process (via its systemd service) instead of an
    // in-process reload, which can deadlock and does not restart plugins.
    function restartShell(): void {
        Quickshell.execDetached(["sh", root.pluginDir + "/restart-shell.sh", Quickshell.shellPath("shell.qml")]);
    }

    function handle(output: string): void {
        const result = output.trim();
        if (result === "PATCHED") {
            console.info("[switcher-app-icons] patched the switcher, restarting the shell");
            root.restartShell();
        } else if (result === "OK") {
            console.info("[switcher-app-icons] patch already in place");
        } else {
            console.warn("[switcher-app-icons] " + result);
            Toaster.toast(qsTr("Alt+Tab App Icons"), qsTr("Caelestia changed in its last update, so this is off for now. Checking for a fix..."), "warning");
            updater.checkNow();
            if (result.startsWith("FAILED+RELOAD"))
                root.restartShell();
        }
    }

    Process {
        running: true
        command: ["python3", "-I", root.pluginDir + "/patch.py", "apply", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: root.handle(text)
        }
    }

    // Opt-in updates: asks before changing anything (see updater/update.sh).
    Updater {
        id: updater

        pluginDir: root.pluginDir
    }
}
