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

    property var song: null // {title, artist, art, playing, next, previous}
    signal media(string what)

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
    Fold {
        shown: !!root.song
        Item {
            width: parent.width; height: 56
            Rectangle {
                id: art
                x: 8; anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40; radius: Theme.r1
                color: Theme.surface
                Ic { anchors.centerIn: parent; name: "volume-2"; visible: cover.status !== Image.Ready }
                Image { id: cover; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(80, 80); source: root.song?.art ?? "" }
            }
            Column {
                anchors { left: art.right; leftMargin: 10; right: keys.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; text: root.song?.title ?? "" }
                Label { width: parent.width; visible: !!text; text: root.song?.artist ?? ""; color: Theme.subtle; font.pixelSize: Theme.small }
            }
            Row {
                id: keys
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [["previous", "previous"], [root.song?.playing ? "pause" : "play", "toggle"], ["next", "next"]]
                    Press {
                        required property var modelData
                        width: 32; height: 32
                        enabled: modelData[1] === "toggle" || !!root.song?.[modelData[1]]
                        opacity: enabled ? 1 : 0.4
                        onPressed: root.media(modelData[1])
                        Ic { anchors.centerIn: parent; name: parent.modelData[0] }
                    }
                }
            }
        }
    }
    Item { width: 1; height: 6 }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 6 }
    // above the button that opens them, so pressing it twice can't shut anything down
    Fold {
        shown: root.leaving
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
