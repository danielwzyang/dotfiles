import QtQuick
import "."

// value is 0 to 1; moved() says where the person put it
Item {
    id: root

    property string icon
    property real value: 0
    signal moved(real to)
    property real shown: value
    Behavior on shown { enabled: !area.pressed; NumberAnimation { duration: Theme.fast; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
    signal iconPressed()

    width: parent ? parent.width : 300
    height: 40

    Press {
        width: 36; height: 32
        anchors.verticalCenter: parent.verticalCenter
        onPressed: root.iconPressed()
        Ic { anchors.centerIn: parent; name: root.icon }
    }

    Item {
        id: track
        anchors { left: parent.left; leftMargin: 44; right: number.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 4; radius: 2
            color: Theme.track
            Rectangle { width: parent.width * root.shown; height: 4; radius: 2; color: Theme.accent }
        }
        Rectangle {
            x: (track.width - width) * root.shown
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 14; radius: 7
            color: Theme.fg
        }
        MouseArea {
            id: area
            anchors.fill: parent
            function at(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
            onPressed: e => at(e.x)
            onPositionChanged: e => at(e.x)
        }
    }

    Label {
        id: number
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: 24
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.value * 100)
        color: Theme.subtle
        font { pixelSize: Theme.small; features: ({ "tnum": 1 }) }
    }
}
