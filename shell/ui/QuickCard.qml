import QtQuick
import "."

Card {
    id: root

    property real volume: 0
    property bool muted: false
    property real brightness: 0
    property bool bluetooth: false
    property bool nightLight: false
    property string battery: ""
    property string batteryIcon: "battery-medium"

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
        Tile { width: (parent.width - 6) / 2; icon: "moon"; title: "Night light"; on: root.nightLight; onPressed: root.toggle("nightlight") }
    }
    Item { width: 1; height: 6 }
    Slide { icon: root.muted ? "volume-x" : "volume-2"; value: root.muted ? 0 : root.volume; onMoved: to => root.setVolume(to); onIconPressed: root.toggleMute() }
    Slide { icon: "sun"; value: root.brightness; onMoved: to => root.setBrightness(to) }
    Item { width: 1; height: 6 }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 6 }
    Item {
        width: parent.width; height: Theme.row
        Ic { x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.batteryIcon }
        Label { x: 36; anchors.verticalCenter: parent.verticalCenter; text: root.battery; color: Theme.muted }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Repeater {
                model: [["settings", "settings"], ["lock", "lock"], ["moon-star", "suspend"], ["rotate-ccw", "reboot"], ["power", "poweroff"]]
                Press {
                    required property var modelData
                    width: 32; height: 32
                    onPressed: root.power(modelData[1])
                    Ic { anchors.centerIn: parent; name: parent.modelData[0] }
                }
            }
        }
    }
}
