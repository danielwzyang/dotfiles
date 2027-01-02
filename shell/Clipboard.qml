import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

PanelWindow {
    id: root

    signal cancel()
    property bool sample: false
    readonly property int count: history.entries.length // for ../test.py
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    WlrLayershell.namespace: "rice-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    History { id: history; active: root.visible && !root.sample }
    MouseArea { anchors.fill: parent; onPressed: root.cancel() }
    Loader {
        anchors.centerIn: parent
        active: root.visible
        focus: true
        sourceComponent: ClipCard {
            entries: root.sample ? [
                { id: "1", title: "Meet in the library at 3" },
                { id: "2", title: "notes for monday" },
                { id: "3", title: "1600 × 1000" }
            ] : history.entries
            onCancel: root.cancel()
            onPick: id => { history.pick(id); root.cancel(); }
            onRemove: id => history.remove(id)
            thumbnail: Component {
                Image {
                    id: thumb
                    fillMode: Image.PreserveAspectFit
                    Process {
                        running: true
                        command: ["bash", history.script, "thumb", thumb.parent.number]
                        stdout: StdioCollector { onStreamFinished: if (text) thumb.source = "data:image/png;base64," + text }
                    }
                }
            }
        }
    }
}
