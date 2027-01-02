import QtQuick
import Quickshell
import "ui"
import "svc"

// the bluetooth devices. a press connects, or unfolds what else there is, a right click always unfolds it
Column {
    id: root
    property var opened: null
    readonly property var devices: (Sys.adapter?.devices.values ?? []).filter(d => d.name && d.name !== d.address.replace(/:/g, "-"))
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))
    readonly property bool looking: Sys.adapter?.discovering ?? false

    width: parent ? parent.width : 300
    Component.onDestruction: if (looking) Sys.adapter.discovering = false

    Repeater {
        model: ScriptModel { values: root.devices } // the same rows stay, so they can unfold and fold
        Column {
            id: item
            required property var modelData
            readonly property var device: modelData
            width: parent.width
            Row36 {
                icon: ({ "audio-headset": "volume-2", "audio-headphones": "volume-2", "audio-card": "volume-2", "input-mouse": "mouse-pointer-2", "input-keyboard": "keyboard" })[item.device.icon] ?? "bluetooth"
                title: item.device.name
                on: item.device.connected
                open: root.opened === item.device
                note: Sys.joining === item.device.address ? "Connecting" : on ? (item.device.batteryAvailable ? Math.round(item.device.battery * 100) + "%" : "Connected") 
                    : Sys.refused === item.device.address ? "Didn't connect" : item.device.paired ? "Saved" : "New"
                onPressed: {
                    if (item.device.connected) return rightPressed();
                    root.opened = null;
                    Sys.join(item.device);
                }
                onRightPressed: if (item.device.paired || item.device.connected) root.opened = open ? null : item.device
            }
            Fold {
                shown: root.opened === item.device
                Row {
                    x: 36; height: 44; spacing: 6
                    Button { anchors.verticalCenter: parent.verticalCenter; text: item.device.connected ? "Disconnect" : "Connect"; onPressed: { root.opened = null; item.device.connected ? item.device.disconnect() : Sys.join(item.device); } }
                    Button { anchors.verticalCenter: parent.verticalCenter; text: "Forget"; onPressed: { root.opened = null; item.device.forget(); } }
                }
            }
        }
    }
    Row36 {
        icon: "plus"
        title: root.looking ? "Looking for devices" : "Add a device"
        note: root.looking ? "Stop" : ""
        onPressed: Sys.adapter.discovering = !root.looking
    }
}
