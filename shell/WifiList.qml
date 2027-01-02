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
        model: Net.names.slice(0, root.all ? 30 : 7)
        Column {
            id: item
            required property string modelData
            readonly property var network: Net.networks.find(n => n.name === modelData) ?? ({})
            width: parent.width

            Row36 {
                icon: Net.bars(item.network)
                title: item.modelData
                on: !!item.network.connected
                note: Net.joining === item.modelData ? "Connecting" : on ? "Connected" : item.network.known ? "Saved" : ""
                spare: note ? 0 : 20
                open: Net.opened === item.modelData || Net.asking === item.modelData
                onPressed: Net.pick(item.modelData)
                Ic { visible: !parent.note && !!item.network.secure; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: "lock"; size: 15; color: Theme.faint }
            }
            Fold {
                shown: Net.opened === item.modelData
                Row {
                    x: 36; height: 44; spacing: 6
                    Button { anchors.verticalCenter: parent.verticalCenter; text: "Disconnect"; onPressed: Net.leave(item.modelData) }
                    Button { anchors.verticalCenter: parent.verticalCenter; text: "Forget"; onPressed: Net.forget(item.modelData) }
                }
            }
            Fold {
                shown: Net.asking === item.modelData
                onShownChanged: if (shown) { field.text = ""; Qt.callLater(() => field.forceActiveFocus()); }
                Rectangle {
                    x: 36; width: parent.width - 46; height: 36
                    radius: Theme.r1
                    color: Theme.bg
                    border { width: 1; color: Net.failed ? Theme.warn : Theme.accent }
                    TextInput {
                        id: field
                        anchors { fill: parent; leftMargin: 10; rightMargin: 40 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: eye.shown ? TextInput.Normal : TextInput.Password
                        color: Theme.fg
                        font { family: Theme.font; pixelSize: Theme.body }
                        onAccepted: if (text) { Net.join(item.modelData, text); text = ""; }
                    }
                    Label { visible: !field.text; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: Net.failed || "Password, then Enter"; color: Theme.subtle }
                    Press {
                        id: eye
                        property bool shown: false
                        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                        width: 30; height: 30
                        onPressed: shown = !shown
                        Ic { anchors.centerIn: parent; name: eye.shown ? "eye-off" : "eye" }
                    }
                }
            }
        }
    }
}
