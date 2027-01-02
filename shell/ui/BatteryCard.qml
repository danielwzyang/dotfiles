import QtQuick
import "."

Card {
    id: root
    property int level: 15
    signal dismiss()
    implicitWidth: 236
    Press {
        width: parent.width; height: Theme.row
        onPressed: root.dismiss()
        Ic { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "battery-1"; color: Theme.warn; size: 22 }
        Label { x: 40; anchors.verticalCenter: parent.verticalCenter; text: root.level === 5 ? "Battery very low, 5%" : "Battery low, 15%"; color: Theme.warn }
        Ic { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "x"; size: 14 }
    }
}
