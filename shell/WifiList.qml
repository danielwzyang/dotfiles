import QtQuick
import "ui"
import "svc"

// the networks, and the password field under the one that needs it
Column {
    id: root
    property bool all: false

    width: parent ? parent.width : 300
    Component.onCompleted: Net.watching = true
    Component.onDestruction: Net.watching = false

    Repeater {
        // by name, so a refresh doesn't empty a half typed password
        model: Net.networks.slice(0, root.all ? 30 : 7).map(n => n.name)
        Column {
            id: item
            required property string modelData
            readonly property var network: Net.networks.find(n => n.name === modelData) ?? ({})
            width: parent.width

            Row36 {
                icon: "wifi"
                title: item.modelData
                on: !!item.network.connected
                note: Net.joining === item.modelData ? "Connecting" : on ? "Connected" : item.network.known ? "Saved" : ""
                spare: note ? 0 : 20
                onPressed: Net.pick(item.modelData)
                Ic { visible: !parent.note && !!item.network.secure; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: "lock"; size: 14; color: Theme.faint }
            }
            Rectangle {
                visible: Net.asking === item.modelData
                x: 36; width: parent.width - 46; height: 36
                radius: Theme.r1
                color: Theme.bg
                border { width: 1; color: Net.failed ? Theme.warn : Theme.accent }
                onVisibleChanged: if (visible) { field.text = ""; field.forceActiveFocus(); }
                TextInput {
                    id: field
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: Theme.fg
                    font { family: Theme.font; pixelSize: Theme.body }
                    onAccepted: if (text) { Net.join(item.modelData, text); text = ""; }
                }
                Label { visible: !field.text; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: Net.failed || "Password, then Enter"; color: Theme.subtle }
            }
        }
    }
}
