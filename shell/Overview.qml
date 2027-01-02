import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

PanelWindow {
    id: root

    signal close()
    property bool sample: false
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "rice-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    onVisibleChanged: {
        if (!visible) { sample = false; return; }
        grid.picked = grid.current >= 1 && grid.current <= 4 ? grid.current : 1;
        if (!sample) scene.refresh();
    }

    Scene { id: scene }
    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() { if (root.visible && !root.sample) scene.refresh(); }
    }
    WorkspaceGrid {
        id: grid
        anchors.fill: parent
        current: root.sample ? 1 : Hyprland.focusedWorkspace?.id ?? 1
        windows: !root.visible ? [] : root.sample ? [
            { n: 1, x: 0, y: 0, width: grid.width / 2, height: grid.height, image: Apps.image(Apps.pinned[0] ?? "application-x-executable") },
            { n: 1, x: grid.width / 2, y: 0, width: grid.width / 2, height: grid.height, image: Apps.image(Apps.pinned[1] ?? "application-x-executable") },
            { n: 1, away: true, image: Apps.image(Apps.pinned[2] ?? "application-x-executable") }
        ] : scene.windows
        onCancel: root.close()
        onGo: (n, c) => { if (!root.sample) scene.go(n, c); root.close(); }
        onMoveTo: (c, n) => { if (!root.sample) scene.send(c, n); }
        onDismiss: c => { if (!root.sample) scene.dismiss(c); }
        preview: Component {
            Item {
                readonly property var entry: parent?.entry ?? null
                Image {
                    visible: !view.hasContent
                    anchors.centerIn: parent
                    width: Math.min(48, parent.width, parent.height); height: width
                    source: parent.entry?.image ?? ""
                }
                ScreencopyView {
                    id: view
                    anchors.centerIn: parent
                    live: true
                    constraintSize: Qt.size(parent.width, parent.height)
                    captureSource: parent.entry?.w ?? null
                }
            }
        }
    }
}
