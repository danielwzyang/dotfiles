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
                onShownChanged: if (shown) { field.text = ""; Qt.callLater(() => item.network.school ? who.focusIt() : field.focusIt()); }
                Column {
                    x: 36; width: parent.width - 46; spacing: 6; bottomPadding: 6
                    Field { id: who; visible: !!item.network.school; width: parent.width; height: 36; hint: "Your name there, often your mail"; onAccepted: field.focusIt() }
                    Field {
                        id: field
                        width: parent.width; height: 36
                        secret: true
                        wrong: !!Net.failed
                        hint: Net.failed || "Password, then Enter"
                        onAccepted: {
                            if (!text || (item.network.school && !who.text)) return;
                            if (item.network.school) Net.enter(item.modelData, who.text, text); else Net.join(item.modelData, text);
                            text = "";
                        }
                    }
                }
            }
        }
    }
}
