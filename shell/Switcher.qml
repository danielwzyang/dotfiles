import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

// alt+tab: hyprland calls next on every tab and done when alt is let go
Scope {
    id: root

    property var windows: []
    property int current: 0
    property double doneAt: 0

    function step(by) {
        if (!windows.length) {
            windows = Apps.recent.slice();
            current = 0;
        }
        if (windows.length) current = (current + by + windows.length) % windows.length;
        // alt was already let go before this got here
        if (Date.now() - doneAt < 60) finish();
    }
    function finish() {
        const to = windows[current];
        windows = [];
        if (to && ToplevelManager.toplevels.values.includes(to)) to.activate();
    }

    IpcHandler {
        target: "switch"
        function next(): void { root.step(1); }
        function previous(): void { root.step(-1); }
        function done(): void {
            root.doneAt = Date.now();
            if (root.windows.length) root.finish();
        }
    }

    // a quick alt+tab switches without showing anything
    property bool shown: false
    onWindowsChanged: windows.length ? wait.restart() : (wait.stop(), shown = false)
    Timer { id: wait; interval: 120; onTriggered: root.shown = true }

    PanelWindow {
        visible: root.shown
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "rice-switch"
        WlrLayershell.layer: WlrLayer.Overlay

        SwitchCard {
            anchors.centerIn: parent
            current: root.current
            windows: root.shown ? root.windows.map(w => ({ w, title: w?.title ?? "", image: w ? Apps.image(Apps.idOf(w)) : "" })) : []
            onPick: index => { root.current = index; root.finish(); }
            preview: Component {
                Item {
                    readonly property var window: parent ? parent.window : null
                    Image { visible: !view.hasContent; anchors.centerIn: parent; width: 56; height: 56; sourceSize: Qt.size(112, 112); source: parent.window?.image ?? "" }
                    ScreencopyView { id: view; anchors.centerIn: parent; constraintSize: Qt.size(240, 150); captureSource: parent.window?.w ?? null }
                }
            }
        }
    }
}
