import QtQuick
import "."

// every panel that opens: one raised surface, a hairline, 8 px inside
Rectangle {
    default property alias content: column.data
    property alias spacing: column.spacing

    color: Theme.raised
    border { width: 1; color: Theme.lineStrong }
    radius: Theme.r3
    implicitWidth: 320
    implicitHeight: column.implicitHeight + 16

    // presses on the card itself don't fall through to what closes it
    MouseArea { anchors.fill: parent }

    Column {
        id: column
        x: 8; y: 8
        width: parent.width - 16
    }
}
