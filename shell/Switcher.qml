import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

// alt+tab: hyprland says next on every tab and done when alt is let go, see ../hypr/keys.lua
Scope {
    id: root

    property var windows: []
    property int current: 0
    property double doneAt: 0
    signal started() // whatever else is open gets out of the way

    function step(by) {
        if (!windows.length) {
            windows = Apps.windows.slice();
            current = 0;
            started();
        }
        if (windows.length) current = (current + by + windows.length) % windows.length;
        // alt was already let go before this got here
        if (Date.now() - doneAt < 60) finish();
    }
    function finish() {
        const to = windows[current];
        windows = [];
        if (to && ToplevelManager.toplevels.values.includes(to)) Apps.show(to);
    }

    function done() {
        doneAt = Date.now();
        if (windows.length) finish();
    }

    GlobalShortcut { name: "switch-next"; description: "Next window"; onPressed: root.step(1) }
    GlobalShortcut { name: "switch-previous"; description: "Previous window"; onPressed: root.step(-1) }
    GlobalShortcut { name: "switch-done"; description: "Go to the picked window"; onPressed: root.done() }
    GlobalShortcut { name: "switch-stop"; description: "Stay where you are"; onPressed: root.windows = [] }
    IpcHandler { // for ../test.sh
        target: "switch"
        function next(): void { root.step(1); }
        function previous(): void { root.step(-1); }
        function done(): void { root.done(); }
        function stop(): void { root.windows = []; }
        function open(): string { return root.windows.map(w => w.title).join("\n"); }
    }

    // a quick alt+tab switches without showing anything. by then the window is already there, only see-through
    property bool shown: false
    onWindowsChanged: windows.length ? wait.restart() : (wait.stop(), shown = false)
    Timer { id: wait; interval: 40; onTriggered: root.shown = true }

    PanelWindow {
        visible: root.windows.length > 0
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "rice-switch"
        WlrLayershell.layer: WlrLayer.Overlay

        MouseArea { anchors.fill: parent; onPressed: root.windows = [] } // a press next to it closes it

        SwitchCard {
            anchors.centerIn: parent
            current: root.current
            opacity: root.shown ? 1 : 0
            windows: root.windows.map(w => ({ w, title: w?.title ?? "", image: w ? Apps.image(Apps.idOf(w)) : "" }))
            onPick: index => { root.current = index; root.finish(); }
            preview: Component {
                Item {
                    readonly property var window: parent ? parent.window : null
                    Timer { id: early; running: true; interval: 250 } // the icon is only for windows without a picture
                    Image { visible: !view.hasContent && !early.running; anchors.centerIn: parent; width: 56; height: 56; sourceSize: Qt.size(112, 112); source: parent.window?.image ?? "" }
                    ScreencopyView { id: view; anchors.centerIn: parent; constraintSize: Qt.size(240, 150); captureSource: parent.window?.w ?? null }
                }
            }
        }
    }
}
