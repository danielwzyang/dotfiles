import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ui"

// super+z or resting on the square button: where the window can go. ../hypr/windows.lua moves it
PanelWindow {
    id: root

    property bool open: false
    property bool byMouse: false
    property var window: null
    readonly property alias card: card // for ../test.py
    signal close()

    visible: open && !!window
    onOpenChanged: {
        window = null;
        if (!open) return;
        ask.running = true;
        if (byMouse) leave.restart(); // as long as it takes to get there
    }
    Timer { id: leave; interval: 900; onTriggered: if (root.byMouse && !card.hovered) root.close() }
    Process {
        id: ask
        command: ["hyprctl", "-j", "activewindow"]
        stdout: StdioCollector {
            onStreamFinished: {
                let got = null;
                try { got = JSON.parse(text); } catch (error) {}
                if (root.open && got?.address) root.window = got; else root.close();
            }
        }
    }

    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: byMouse ? only : null
    Region { id: only; item: card }
    WlrLayershell.namespace: "rice-snap"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && !byMouse ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onPressed: root.close() }
    SnapCard {
        id: card
        readonly property var at: root.window?.at ?? [0, 0]
        readonly property var size: root.window?.size ?? [0, 0]
        x: Math.max(8, Math.min(root.width - width - 8, at[0] - (root.screen?.x ?? 0) + size[0] - 45 - width / 2))
        y: Math.max(8, Math.min(root.height - height - 56, at[1] - (root.screen?.y ?? 0) + 46))
        onHoveredChanged: if (hovered) leave.stop(); else { leave.interval = 300; leave.restart(); }
        onCancel: root.close()
        onPick: (parts, index) => {
            Quickshell.execDetached(["hyprctl", "eval", `window_snap("${root.window.address}", ${index + 1}, { ${parts.map(p => `"${p}"`).join(", ")} })`]);
            root.close();
        }
    }
    onVisibleChanged: if (visible) { leave.interval = 900; card.current = -1; card.forceActiveFocus(); }
}
