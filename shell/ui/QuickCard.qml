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
    property bool awake: false
    property bool hasVpn: false
    property bool vpn: false
    property bool vpnBusy: false
    property bool vpnFailed: false
    property Component vpns // under its arrow, when there is more than one
    property bool tunnels: false
    property string battery: ""
    property string batteryIcon: "battery-5"
    property int batteryLevel: 0

    property var song: null // {title, artist, art, playing, next, previous}
    signal media(string what)

    property bool leaving: false // the power rows are open
    property Component devices // bluetooth's, under its arrow
    property bool listing: false
    onBluetoothChanged: if (!bluetooth) listing = false

    implicitWidth: 340

    signal setVolume(real to)
    signal toggleMute()
    property var outputs: [] // {name, on}, where the sound can go
    property bool choosing: false
    signal pickOutput(int index)
    signal setBrightness(real to)
    signal toggle(string what)
    signal power(string what)

    Row {
        width: parent.width
        spacing: 6
        Tile { width: (parent.width - 6) / 2; icon: "bluetooth"; title: "Bluetooth"; on: root.bluetooth; onPressed: root.toggle("bluetooth"); more: root.bluetooth && !!root.devices; unfolded: root.listing; onUnfold: { root.tunnels = false; root.listing = !root.listing; } }
        Tile { width: (parent.width - 6) / 2; icon: "eye"; title: "Eye comfort"; on: root.nightLight; onPressed: root.toggle("nightlight") }
    }
    Fold {
        id: list
        shown: root.listing
        Item { width: 1; height: 6 }
        Flickable {
            width: parent.width; height: Math.min(contentHeight, 250)
            contentHeight: inside.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Loader { id: inside; width: parent.width; active: list.visible; sourceComponent: root.devices }
        }
    }
    Item { width: 1; height: 6 }
    Row {
        width: parent.width
        spacing: 6
        Tile { visible: root.hasVpn; width: (parent.width - 6) / 2; icon: "shield"; title: root.vpnBusy ? root.vpn ? "Stopping" : "Connecting" : root.vpnFailed && !root.vpn ? "VPN failed" : "VPN"; on: root.vpn; onPressed: root.toggle("vpn"); more: !!root.vpns; unfolded: root.tunnels; onUnfold: { root.listing = false; root.tunnels = !root.tunnels; } }
        Tile { width: root.hasVpn ? (parent.width - 6) / 2 : parent.width; icon: "coffee"; title: "Stay awake"; on: root.awake; onPressed: root.toggle("awake") }
    }
    Fold {
        shown: root.tunnels && !!root.vpns
        Item { width: 1; height: 6 }
        Loader { width: parent.width; sourceComponent: root.vpns }
    }
    Item { width: 1; height: 6 }
    Item {
        width: parent.width; height: loud.height
        Slide { id: loud; width: parent.width - (where.visible ? 32 : 0); icon: root.soundIcon; value: root.muted ? 0 : root.volume; onMoved: to => root.setVolume(to); onIconPressed: root.toggleMute() }
        Press {
            id: where
            visible: root.outputs.length > 1
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 32; height: 32
            open: root.choosing
            onPressed: root.choosing = !root.choosing
            Ic {
                anchors.centerIn: parent
                name: "chevron-down"
                rotation: root.choosing ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
            }
        }
    }
    Fold {
        shown: root.choosing && root.outputs.length > 1
        Repeater {
            model: root.outputs
            Row36 {
                required property var modelData
                required property int index
                on: modelData.on
                icon: on ? "check" : ""
                title: modelData.name
                onPressed: root.pickOutput(index)
            }
        }
    }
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
        Press {
            anchors.verticalCenter: parent.verticalCenter
            width: left.x + left.implicitWidth + 10; height: 32
            onPressed: root.power("battery")
            Ic { x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.batteryIcon; color: Theme.charge(root.batteryLevel) }
            Label { id: left; x: 36; anchors.verticalCenter: parent.verticalCenter; text: root.battery; color: Theme.muted }
        }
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
