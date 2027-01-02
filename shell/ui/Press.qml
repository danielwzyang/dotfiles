import QtQuick
import "."

// anything that can be pressed: quiet hover, darker while pressed or open
Rectangle {
    id: root

    property bool open: false
    property bool hoverable: true
    readonly property alias hovered: mouse.containsMouse
    readonly property alias down: mouse.pressed
    signal pressed()
    signal middlePressed()
    signal rightPressed()
    signal moved(point at) // the mouse on it, in the window

    radius: Theme.r1
    color: open || mouse.pressed ? Theme.press : mouse.containsMouse && hoverable ? Theme.hover : Qt.alpha(Theme.hover, 0) // not "transparent", that fades through black
    // at once on the way in, so moving down a list never lights two
    Behavior on color { enabled: !mouse.containsMouse; ColorAnimation { duration: Theme.fast } }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onPositionChanged: e => root.moved(mapToItem(null, e.x, e.y))
        onClicked: e => e.button === Qt.MiddleButton ? root.middlePressed() : e.button === Qt.RightButton ? root.rightPressed() : root.pressed()
    }
}
