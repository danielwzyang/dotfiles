pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// see vpn.sh
Singleton {
    id: root
    property var all: [] // [{id, name, on}]
    property string busy: ""
    property string failed: ""
    readonly property bool on: all.some(v => v.on)
    property bool watching: false // the menu is open

    function refresh() { list.running = true; }
    function press(id) { const v = all.find(v => v.id === id); if (v) go(v.on ? "down" : "up", v); }
    // the switch: off is whatever is on, on is the last one used
    function toggle() {
        const v = all.find(v => v.on) ?? all.find(v => v.id === kept.last) ?? all[0];
        if (v) go(v.on ? "down" : "up", v);
    }
    function go(way, v) {
        if (act.running) return;
        failed = "";
        busy = v.id;
        if (way === "up") kept.last = v.id;
        act.command = ["bash", script, way, v.id];
        act.running = true;
    }

    function login(id, name, word) {
        if (act.running) return;
        failed = "";
        busy = id;
        Run.script("vpn", ["login", id, name], (said, code) => { if (code) failed = id; busy = ""; refresh(); }, word + "\n");
    }

    readonly property string script: Quickshell.shellPath("svc/vpn.sh")
    Process {
        id: act
        onExited: code => { if (code) root.failed = root.busy; root.busy = ""; root.refresh(); Net.recheck(); }
    }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: root.watching; onTriggered: root.refresh() }
    Process {
        id: list
        command: ["bash", root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = text.split("\n").filter(Boolean).map(line => { const [id, on, ...name] = line.split("\t"); return { id, on: on === "1", name: name.join(" ") }; });
                if (JSON.stringify(now) !== JSON.stringify(root.all)) root.all = now;
            }
        }
    }
    FileView {
        path: Quickshell.statePath("vpn.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property string last: "" }
    }
}
