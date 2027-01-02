import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ui"

// super+period. the picked one is typed into the window you were in
PanelWindow {
    id: root

    property bool open: false
    readonly property var card: loader.item // for ../test.py
    signal close()
    visible: open
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    WlrLayershell.namespace: "rice-emoji"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    FileView {
        path: Quickshell.statePath("emoji.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property list<string> recent: [] }
    }
    MouseArea { anchors.fill: parent; onPressed: root.close() }
    Loader {
        id: loader
        anchors.centerIn: parent
        active: root.visible
        focus: true
        sourceComponent: EmojiCard {
            recent: kept.recent
            onCancel: root.close()
            onPick: emoji => {
                root.close();
                kept.recent = [emoji, ...kept.recent.filter(e => e !== emoji)].slice(0, 20);
                // once the window has the keyboard again. without wtype it is at least copied
                Quickshell.execDetached(["sh", "-c", 'sleep .12; wtype -- "$1" || printf %s "$1" | wl-copy', "-", emoji]);
            }
        }
    }
}
