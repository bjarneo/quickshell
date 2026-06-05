import QtQuick
import Quickshell.Io

Item {
    id: root

    property bool active: false
    property var items: []
    property bool running: probe.running

    function refresh() {
        if (!root.active) return;
        probe.running = false;
        probe.running = true;
    }

    onActiveChanged: if (active) refresh()

    Process {
        id: probe
        running: false
        command: ["bash", "-lc",
            "script=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/desktop/scripts/clipboard-items.sh; "
            + "[ -x \"$script\" ] && \"$script\" || printf '[]\\n'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.items = JSON.parse(this.text || "[]");
                } catch (e) {
                    root.items = [];
                }
            }
        }
    }
}
