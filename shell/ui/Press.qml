import QtQuick
import "."

// anything that can be pressed: quiet hover, darker while pressed or open
Rectangle {
    id: root

    property bool open: false
    property bool hoverable: true
    readonly property alias hovered: mouse.containsMouse
    signal pressed()
    signal middlePressed()

    radius: Theme.r1
    color: open || mouse.pressed ? Theme.press : mouse.containsMouse && hoverable ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: e => e.button === Qt.MiddleButton ? root.middlePressed() : root.pressed()
    }
}
