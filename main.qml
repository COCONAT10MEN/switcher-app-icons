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

    // Plugin icon for Settings -> Plugins. Settings draws font icons a couple of
    // pixels off centre, so this is an SVG of the Material Symbols glyph instead,
    // drawn in your current theme colours and redrawn when they change. It's
    // deleted while the plugin isn't running, so it can't go stale.
    readonly property string glyphPath: "M821.49 362.75V432.03H818.23Q818.23 432.03 818.23 432.03Q818.23 432.03 818.23 432.03V818.23Q818.23 818.23 818.23 818.23Q818.23 818.23 818.23 818.23H307.2Q307.2 818.23 307.2 818.23Q307.2 818.23 307.2 818.23V693.49H237.78V818.1Q237.78 846.19 258.46 866.91Q279.13 887.62 307.3 887.62H818.1Q846.19 887.62 866.91 866.91Q887.62 846.19 887.62 818.1V432.27Q887.62 404.18 866.91 383.47Q846.19 362.75 818.1 362.75ZM142 72.62Q113.9 72.62 93.26 93.24Q72.62 113.87 72.62 141.84V559.19Q72.62 587.25 93.26 607.95Q113.9 628.65 141.9 628.65H679.68Q711.34 628.65 734 606.37Q756.66 584.08 756.66 552.77V141.84Q756.66 113.87 735.93 93.24Q715.2 72.62 687.18 72.62ZM304.18 689.5V818.57Q304.18 818.57 304.18 818.57Q304.18 818.57 304.18 818.57H821.65Q821.65 818.57 821.65 818.57Q821.65 818.57 821.65 818.57V423.89V591.84Q821.65 633 793.39 661.25Q765.12 689.5 724.34 689.5Z"

    function iconHex(c: color): string {
        const h = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }

    readonly property string iconSvg: '<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 48 48">'
        + '<path transform="translate(12.3696 35.6304) scale(0.024224 -0.024224)" fill="' + iconHex(Colours.palette.m3onSecondaryContainer) + '" d="' + glyphPath + '"/>'
        + '</svg>\n'

    onIconSvgChanged: iconFile.setText(iconSvg)
    Component.onCompleted: iconFile.setText(iconSvg)
    Component.onDestruction: Quickshell.execDetached(["rm", "-f", root.pluginDir + "/icon.svg"])

    FileView {
        id: iconFile

        path: root.pluginDir + "/icon.svg"
        printErrors: false
    }

    // Opt-in updates: asks before changing anything (see updater/update.sh).
    Updater {
        id: updater

        pluginDir: root.pluginDir
    }
}
