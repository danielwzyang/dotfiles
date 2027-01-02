import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    property var files: []
    property string asking: "" // whose name and password are wanted
    property string added: ""
    property bool looked: false
    spacing: 20
    function look() { Run.script("vpn", ["files"], said => { files = said.split("\n").filter(Boolean); looked = true; }); }
    Component.onCompleted: { Vpn.refresh(); look(); }
    Timer { running: true; repeat: true; interval: 3000; onTriggered: Vpn.refresh() }

    Group {
        visible: Vpn.all.length > 0
        Repeater {
            model: ScriptModel { values: Vpn.all; objectProp: "id" }
            Column {
                id: item
                required property var modelData
                readonly property bool ours: modelData.id === "v2raya"
                width: parent.width
                Option {
                    title: item.modelData.name
                    note: Vpn.busy === item.modelData.id ? (item.modelData.on ? "Stopping" : "Connecting") : item.modelData.on ? "Connected" : Vpn.failed === item.modelData.id ? "Didn't connect" : "Off"
                    Button { visible: item.ours; text: "Servers"; onPressed: Quickshell.execDetached(["xdg-open", "http://127.0.0.1:2017"]) }
                    Button { visible: !item.ours; text: "Login"; onPressed: root.asking = root.asking === item.modelData.id ? "" : item.modelData.id }
                    Button { visible: !item.ours; text: "Remove"; onPressed: Run.script("vpn", ["remove", item.modelData.id], () => Vpn.refresh()) }
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: item.modelData.on; onPressed: Vpn.press(item.modelData.id) }
                }
                Fold {
                    shown: root.asking === item.modelData.id
                    Row {
                        x: 10; height: 44; spacing: 6
                        Field { id: name; width: 180; hint: "Name"; onAccepted: word.focusIt() }
                        Field { id: word; width: 180; hint: "Password"; secret: true; onAccepted: go.pressed() }
                        Button {
                            id: go
                            text: "Connect"; strong: true
                            onPressed: if (name.text && word.text) { Vpn.login(item.modelData.id, name.text, word.text); word.text = ""; root.asking = ""; }
                        }
                    }
                }
            }
        }
    }
    Group {
        title: "Add one from a file"
        Repeater {
            model: root.files
            Row36 {
                required property string modelData
                icon: "shield"
                title: modelData.split("/").pop()
                note: root.added === modelData ? "Added" : root.added === "!" + modelData ? "Didn't work" : "Add"
                onPressed: Run.script("vpn", ["add", modelData], (said, code) => { root.added = (code ? "!" : "") + modelData; Vpn.refresh(); })
            }
        }
        Label { visible: root.looked && !root.files.length; leftPadding: 10; height: 44; text: "Download an .ovpn file and it shows up here"; color: Theme.subtle }
    }
}
