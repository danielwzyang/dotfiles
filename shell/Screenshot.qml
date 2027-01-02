import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "ui"
import "svc"

Scope {
    id: root

    property bool locked: false
    property string file: ""
    property var windows: []
    property bool picking: false
    signal frozen()

    function start(full) {
        if (locked || shot.running) return;
        file = "";
        shot.command = ["bash", Quickshell.shellPath("svc/shot.sh"), full ? "screen" : "pick"];
        shot.stdinEnabled = !full;
        shot.running = true;
    }
    // the same as choosing an area by hand, for ../test.py
    function take(what, area) {
        if (!choose(area)) return false; // not on the screen yet
        snip.item.crop(what);
        return true;
    }
    function draw(tool, points) {
        const on = snip.item;
        on.tool = tool;
        on.marks = [...on.marks, on.mark(points.map(p => Qt.point(p[0], p[1])))];
    }
    function choose(area) {
        if (!snip.item || snip.item.width <= 0) return false;
        snip.item.chosen = area;
        return snip.item.ready;
    }
    function finish(crop) {
        picking = false;
        if (shot.running && shot.stdinEnabled) {
            shot.write(crop + "\n");
            shot.stdinEnabled = false;
        }
        file = "";
        windows = [];
    }
    function film(area) {
        const on = top.screen, [x, y, size] = area.split(/[, ]/);
        finish("cancel");
        Rec.start(area === "screen" ? on.name : `${+x + on.x},${+y + on.y} ${size}`);
    }
    onLockedChanged: if (locked) finish("cancel")
    GlobalShortcut { name: "screenshot"; description: "Screenshot"; onPressed: root.start(false) }
    GlobalShortcut { name: "record"; description: "Record the screen"; onPressed: Rec.running ? Rec.stop() : root.start(false) }
    GlobalShortcut { name: "screen"; description: "Whole screen"; onPressed: root.start(true) }
    Process {
        id: shot
        onExited: root.finish("cancel")
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("said ")) return Note.say(line.slice(5));
                if (root.locked || !shot.stdinEnabled) return;
                if (!root.file) { root.file = line; return; }
                const n = Hyprland.focusedWorkspace?.id;
                try {
                    root.windows = JSON.parse(line).filter(c => !c.hidden && (c.pinned || c.workspace.id === n));
                } catch (error) { root.windows = []; }
                root.frozen();
                root.picking = true;
            }
        }
    }
    // the recorder only looks up when the screen changes, so something has to change for it to notice the end
    PanelWindow {
        visible: Rec.ending
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#01000000"
        mask: Region {}
        WlrLayershell.namespace: "rice-end"
        WlrLayershell.layer: WlrLayer.Overlay
    }
    PanelWindow {
        id: top
        visible: root.picking
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "rice-screenshot"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Loader {
            id: snip
            anchors.fill: parent
            active: root.picking
            focus: true
            sourceComponent: Snip {
                picture: root.file ? "file://" + root.file : ""
                windows: root.windows
                onCancel: root.finish("cancel")
                onTake: (what, crop) => what === "record" ? root.film(crop) : root.finish(what + " " + crop)
            }
        }
    }
}
