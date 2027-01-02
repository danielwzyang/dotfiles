import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string script: Quickshell.shellPath("svc/clip.sh")
    property var entries: []
    property bool active: false
    property bool pending: false

    Process { running: true; stdinEnabled: true; command: ["bash", root.script, "watch"] }

    function refresh() {
        pending = list.running || change.running;
        if (active && !pending) list.running = true;
    }
    onActiveChanged: { entries = []; refresh(); }
    function pick(id) { if (active) Quickshell.execDetached(["bash", script, "copy", id]); }
    function remove(id) {
        if (!active || change.running) return;
        change.command = id ? ["bash", script, "delete", id] : ["cliphist", "wipe"];
        change.running = true;
    }

    Process { id: change; onExited: root.refresh() }
    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.active || root.pending) return;
                root.entries = text.split("\n").filter(s => /^\d+\t/.test(s)).slice(0, 200).map(s => {
                    const [id, ...rest] = s.split("\t");
                    const title = rest.join(" ");
                    return { id, title, image: title.startsWith("[[ binary data ") };
                });
            }
        }
        onExited: if (root.pending) Qt.callLater(root.refresh)
    }
}
