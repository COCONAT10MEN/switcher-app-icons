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
    readonly property string glyphPath: "M687.2 141.9Q687.2 141.9 687.2 141.9Q687.2 141.9 687.2 141.9V559.1Q687.2 559.1 687.2 559.1Q687.2 559.1 687.2 559.1H141.9Q141.9 559.1 141.9 559.1Q141.9 559.1 141.9 559.1V141.9Q141.9 141.9 141.9 141.9Q141.9 141.9 141.9 141.9ZM821.5 362.8V432H818.2Q818.2 432 818.2 432Q818.2 432 818.2 432V818.2Q818.2 818.2 818.2 818.2Q818.2 818.2 818.2 818.2H307.2Q307.2 818.2 307.2 818.2Q307.2 818.2 307.2 818.2V693.5H237.8V818.1Q237.8 846.2 258.5 866.9Q279.1 887.6 307.3 887.6H818.1Q846.2 887.6 866.9 866.9Q887.6 846.2 887.6 818.1V432.3Q887.6 404.2 866.9 383.5Q846.2 362.8 818.1 362.8ZM142 72.6Q113.9 72.6 93.3 93.2Q72.6 113.9 72.6 141.8V559.2Q72.6 587.2 93.3 608Q113.9 628.7 141.9 628.7H679.7Q711.3 628.7 734 606.4Q756.7 584.1 756.7 552.8V141.8Q756.7 113.9 735.9 93.2Q715.2 72.6 687.2 72.6ZM309.2 687.8V813.6Q309.2 813.6 309.2 813.6Q309.2 813.6 309.2 813.6H816.6Q816.6 813.6 816.6 813.6Q816.6 813.6 816.6 813.6V428.9V592.6Q816.6 632.7 788.9 660.2Q761.2 687.8 721.2 687.8ZM685.5 142.7H143.7Q143.7 142.7 143.7 142.7Q143.7 142.7 143.7 142.7V558.7Q143.7 558.7 143.7 558.7Q143.7 558.7 143.7 558.7H685.5Q685.5 558.7 685.5 558.7Q685.5 558.7 685.5 558.7V142.7Q685.5 142.7 685.5 142.7Q685.5 142.7 685.5 142.7Z"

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
