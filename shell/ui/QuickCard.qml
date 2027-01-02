import QtQuick
import "."

Card {
    id: root

    property real volume: 0
    property bool muted: false
    property string soundIcon: "volume-2"
    property real brightness: 0
    property bool bluetooth: false
    property bool nightLight: false
    property string battery: ""
    property string batteryIcon: "battery-5"

    property bool leaving: false // the power rows are open

    implicitWidth: 340

    signal setVolume(real to)
    signal toggleMute()
    signal setBrightness(real to)
    signal toggle(string what)
    signal power(string what)

    Row {
        width: parent.width
        spacing: 6
        Tile { width: (parent.width - 6) / 2; icon: "bluetooth"; title: "Bluetooth"; on: root.bluetooth; onPressed: root.toggle("bluetooth") }
        Tile { width: (parent.width - 6) / 2; icon: "eye"; title: "Eye comfort"; on: root.nightLight; onPressed: root.toggle("nightlight") }
    }
    Item { width: 1; height: 6 }
    Slide { icon: root.soundIcon; value: root.muted ? 0 : root.volume; onMoved: to => root.setVolume(to); onIconPressed: root.toggleMute() }
    Slide { icon: "sun"; value: root.brightness; onMoved: to => root.setBrightness(to) }
    Item { width: 1; height: 6 }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 6 }
    // above the button that opens them, so pressing it twice can't shut anything down
    Item {
        width: parent.width
        height: root.leaving ? rows.height : 0
        opacity: root.leaving ? 1 : 0
        visible: height > 0
        enabled: root.leaving
        clip: true
        Behavior on height { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        Behavior on opacity { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        Column {
            id: rows
            width: parent.width
            Repeater {
                model: [["moon-star", "Sleep", "suspend"], ["rotate-ccw", "Restart", "reboot"], ["power", "Shut down", "poweroff"], ["log-out", "Log out", "logout"]]
                Row36 {
                    required property var modelData
                    icon: modelData[0]
                    title: modelData[1]
                    onPressed: root.power(modelData[2])
                }
            }
        }
    }
    Item {
        width: parent.width; height: Theme.row
        Ic { x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.batteryIcon }
        Label { x: 36; anchors.verticalCenter: parent.verticalCenter; text: root.battery; color: Theme.muted }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Repeater {
                model: [["settings", "settings"], ["lock", "lock"], ["power", ""]]
                Press {
                    required property var modelData
                    width: 32; height: 32
                    open: !modelData[1] && root.leaving
                    onPressed: modelData[1] ? root.power(modelData[1]) : root.leaving = !root.leaving
                    Ic { anchors.centerIn: parent; name: parent.modelData[0] }
                }
            }
        }
    }
}
