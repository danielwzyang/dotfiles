import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "ui"
import "svc"

// a window went to one side: what goes in the part that is still empty. ../hypr/windows.lua asks and moves them
PanelWindow {
    id: root

    property string first: "" // the address of the window that is there already
    property var empty: [] // parts that are, "x,y,width,height" in twelfths
    property var used: [] // windows that got a part
    property int current: 0
    readonly property var windows: first && empty.length ? Apps.windows.filter(w => { const a = "0x" + w.HyprlandToplevel.address; return a !== first && !used.includes(a) && !w.fullscreen; }) : []
    onWindowsChanged: Qt.callLater(check)
    function check() {
        current = Math.max(0, Math.min(current, windows.length - 1));
        if (first && !windows.length) close(); // the last one was closed
    }
    signal opened()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("rice-pick,")) return;
            const at = event.data.indexOf(",", 10), key = event.data.slice(10, at);
            root.first = "";
            root.used = [];
            root.current = 0;
            root.empty = event.data.slice(at + 1).split(";").filter(Boolean);
            root.first = key;
            if (key) { root.opened(); area.forceActiveFocus(); }
        }
        function onFocusedWorkspaceChanged() { root.close(); }
    }
    function close() {
        if (!first) return;
        const key = first;
        first = "";
        Quickshell.execDetached(["hyprctl", "eval", `window_alone("${key}")`]);
    }
    function pick(index) {
        const w = windows[index];
        if (!w) return;
        const key = first, other = "0x" + w.HyprlandToplevel.address, place = empty[0], last = empty.length === 1 || windows.length === 1;
        if (last) first = "";
        else { used = [...used, other]; current = 0; empty = empty.slice(1); }
        Quickshell.execDetached(["hyprctl", "eval", `window_beside("${key}", "${other}", "${place}", ${last})`]);
    }

    visible: !!first && windows.length > 0
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    WlrLayershell.namespace: "rice-beside"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onPressed: root.close() }
    Rectangle {
        id: area
        property var at: [6, 0, 6, 12]
        Connections { target: root; function onEmptyChanged() { if (root.empty.length) area.at = root.empty[0].split(",").map(Number); } } // stays while it fades out
        x: Math.floor(root.width * at[0] / 12); y: Math.floor(root.height * at[1] / 12)
        width: Math.floor(root.width * (at[0] + at[2]) / 12) - x; height: Math.floor(root.height * (at[1] + at[3]) / 12) - y
        color: Theme.bg
        focus: true
        Keys.onPressed: e => {
            const by = { [Qt.Key_Right]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Left]: -1, [Qt.Key_Backtab]: -1, [Qt.Key_Down]: card.most, [Qt.Key_Up]: -card.most }[e.key];
            e.accepted = true;
            if (by) { const to = root.current + by; if (to >= 0 && to < root.windows.length) root.current = to; }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.pick(root.current);
            else if (![Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R].includes(e.key)) root.close();
        }
        MouseArea { anchors.fill: parent; onPressed: root.close() }
        SwitchCard {
            id: card
            anchors.centerIn: parent
            most: Math.max(1, Math.min(Math.floor((area.width - 48) / 260), Math.ceil(Math.sqrt(root.windows.length))))
            scale: Math.min(1, (area.width - 32) / width, (area.height - 32) / height)
            current: root.current
            windows: root.windows.map(w => ({ w, title: w?.title ?? "", image: w ? Apps.image(Apps.idOf(w)) : "" }))
            onPick: index => root.pick(index)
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
