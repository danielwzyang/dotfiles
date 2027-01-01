import QtQuick
import "."

// an on/off switch with its name
Press {
    id: root

    property string icon
    property string title
    property bool on: false

    height: 44
    radius: Theme.r2
    border { width: 1; color: on ? "transparent" : Theme.line }
    color: on ? Theme.accentBg : hovered ? Theme.hover : Theme.surface

    Ic {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: root.on ? Theme.accent : Theme.subtle
    }
    Label {
        anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: root.title
        color: root.on ? Theme.fg : Theme.muted
    }
}
