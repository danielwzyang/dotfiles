import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "ui"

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
        if (!snip.item) return false;
        snip.item.chosen = area;
        if (!snip.item.ready) return false;
        snip.item.crop(what);
        return true;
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
    onLockedChanged: if (locked) finish("cancel")
    GlobalShortcut { name: "screenshot"; description: "Screenshot"; onPressed: root.start(false) }
    GlobalShortcut { name: "screen"; description: "Whole screen"; onPressed: root.start(true) }
    Process {
        id: shot
        onExited: root.finish("cancel")
        stdout: SplitParser {
            onRead: line => {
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
    PanelWindow {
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
                onTake: (what, crop) => root.finish(what + " " + crop)
            }
        }
    }
}
