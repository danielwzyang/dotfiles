import QtQuick
import "."

// the windows of one app, small, above its icon. windows: [{w, title}]
Card {
    id: root

    property var windows: []
    property Component preview
    property alias hovered: over.hovered
    signal pick(int index)
    signal dismiss(int index)
    readonly property int wide: Math.min(224, (maximumWidth - 16) / Math.max(1, windows.length))
    property real maximumWidth: 1600

    implicitWidth: windows.length * wide + 16
    HoverHandler { id: over }
    Row {
        Repeater {
            model: root.windows.length
            Press {
                id: item
                required property int index
                readonly property var window: root.windows[index] ?? null
                width: root.wide; height: 168
                radius: Theme.r2
                onPressed: root.pick(index)
                onMiddlePressed: root.dismiss(index)
                Label { x: 10; y: 6; height: 24; width: parent.width - 44; verticalAlignment: Text.AlignVCenter; text: item.window?.title ?? ""; font.pixelSize: Theme.small }
                Press {
                    anchors { right: parent.right; top: parent.top; margins: 4 }
                    width: 28; height: 28
                    opacity: item.hovered || hovered ? 1 : 0
                    onPressed: root.dismiss(item.index)
                    Ic { anchors.centerIn: parent; name: "x"; size: 14 }
                }
                Rectangle {
                    x: 8; y: 34; width: parent.width - 16; height: parent.height - 42
                    radius: Theme.r1
                    color: Theme.bg
                    clip: true
                    Loader { anchors.fill: parent; sourceComponent: root.preview; property var window: item.window }
                }
            }
        }
    }
}
