import QtQuick
import "."

Rectangle {
    id: root
    property bool on: false
    signal pressed()

    width: 36; height: 20; radius: 10
    color: on ? Theme.accent : Theme.track
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Rectangle {
        x: root.on ? 18 : 2; y: 2
        width: 16; height: 16; radius: 8
        color: root.on ? Theme.bg : Theme.muted
        Behavior on x { NumberAnimation { duration: Theme.fast; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
    }
    MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.pressed() }
}
