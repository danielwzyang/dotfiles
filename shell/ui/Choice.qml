import QtQuick
import "."

// pick one of a few. options: [[value, name], ...]
Rectangle {
    id: root
    property var options: []
    property var value
    signal picked(var to)

    width: row.implicitWidth + 4; height: 32
    radius: Theme.r2
    color: Theme.bg
    border { width: 1; color: Theme.line }
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            model: root.options
            Press {
                required property var modelData
                width: name.implicitWidth + 24; height: 28
                open: modelData[0] === root.value
                onPressed: root.picked(modelData[0])
                Label { id: name; anchors.centerIn: parent; text: parent.modelData[1]; color: parent.open ? Theme.fg : Theme.muted }
            }
        }
    }
}
