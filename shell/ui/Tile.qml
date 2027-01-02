import QtQuick
import "."

// an on/off switch with its name, and an arrow when there is more behind it
Press {
    id: root

    property string icon
    property string title
    property bool on: false
    property bool more: false
    property bool unfolded: false
    signal unfold()
    onRightPressed: if (more) unfold()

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
        anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: root.more ? 40 : 8; verticalCenter: parent.verticalCenter }
        text: root.title
        color: root.on ? Theme.fg : Theme.muted
    }
    Press {
        visible: root.more
        color: !root.on ? open || hovered ? Theme.press : "transparent" : Qt.alpha(Theme.accent, open || down ? 0.22 : hovered ? 0.12 : 0) // blue like the rest of it
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 32; height: 36
        open: root.unfolded
        onPressed: root.unfold()
        onRightPressed: root.unfold()
        Ic {
            anchors.centerIn: parent
            name: "chevron-down"
            color: root.on ? Theme.accent : Theme.muted
            rotation: root.unfolded ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        }
    }
}
