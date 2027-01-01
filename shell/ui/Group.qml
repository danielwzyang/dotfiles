import QtQuick
import "."

// a titled box of setting rows
Column {
    id: root
    default property alias content: rows.data
    property string title

    width: parent ? parent.width : 400
    spacing: 8

    Label { visible: !!root.title; text: root.title; color: Theme.subtle; font.pixelSize: Theme.small; leftPadding: 2 }
    Rectangle {
        width: parent.width
        height: rows.implicitHeight + 12
        radius: Theme.r3
        color: Theme.surface
        border { width: 1; color: Theme.line }
        Column { id: rows; x: 6; y: 6; width: parent.width - 12 }
    }
}
