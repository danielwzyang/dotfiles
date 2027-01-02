import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// clients is in paint order, and stays as it was until the new list is there
Scope {
    id: root

    property var clients: []
    property bool pending: false
    property bool ready: false
    readonly property var windows: {
        const all = ToplevelManager.toplevels.values;
        return clients.filter(c => /^0x[0-9a-f]+$/.test(c.address)).map(c => {
            const w = all.find(w => w && "0x" + w.HyprlandToplevel.address === c.address);
            const away = /^special:min([1-4])$/.exec(c.workspace.name);
            return { w, address: c.address, n: away ? +away[1] : c.workspace.id, away: !!away,
                x: c.at[0], y: c.at[1], width: c.size[0], height: c.size[1], image: Apps.image(w ? Apps.idOf(w) : c.class) };
        }).filter(c => c.n >= 1 && c.n <= 4);
    }

    function refresh() {
        ready = false;
        pending = read.running || move.running;
        if (!pending) read.running = true;
    }
    function send(c, n) {
        if (move.running || c.n === n) return;
        move.command = ["hyprctl", "eval", `window_to("${c.address}", ${n})`];
        move.running = true;
    }
    function go(n, c) {
        if (c) Quickshell.execDetached(["hyprctl", "eval", `window_press("${c.address}", "show")`]);
        else Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ workspace = ${n} })`]);
    }

    function dismiss(c) {
        if (c.w) c.w.close();
        else Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.window.close({ window = "address:${c.address}" })`]);
    }

    Process { id: move; onExited: root.refresh() }
    Process {
        id: read
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.pending || move.running || !text.trim()) return;
                root.clients = JSON.parse(text);
                root.ready = true;
            }
        }
        onExited: if (root.pending && !move.running) Qt.callLater(root.refresh)
    }
}
