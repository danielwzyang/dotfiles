import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    property var mine: [] // [{name, main, how, waiting}]
    property var near: [] // [[name, address]]
    property bool looking: true
    property string adding: ""
    property string failed: ""
    property string opened: ""
    spacing: 20
    function refresh() {
        Run.script("printers", ["list"], said => mine = said.split("\n").filter(Boolean).map(l => { const [name, main, how, waiting] = l.split("\t"); return { name, main: main === "1", how, waiting: +waiting }; }));
    }
    function look() { looking = true; Run.script("printers", ["found"], said => { near = said.split("\n").filter(Boolean).map(l => l.split("\t")); looking = false; }); }
    function act(args) { Run.script("printers", args, () => refresh()); }
    function add(name, address) {
        if (adding) return;
        failed = ""; adding = address;
        Run.script("printers", ["add", name, address], (said, code) => { if (code) failed = address; adding = ""; refresh(); });
    }
    function nice(name) { return name.replace(/_/g, " "); }
    Component.onCompleted: { refresh(); look(); }
    Timer { running: true; repeat: true; interval: 4000; onTriggered: root.refresh() }

    Group {
        visible: root.mine.length > 0
        title: "Your printers"
        Repeater {
            model: ScriptModel { values: root.mine; objectProp: "name" }
            Column {
                id: item
                required property var modelData
                width: parent.width
                Row36 {
                    icon: "print"
                    title: root.nice(item.modelData.name)
                    on: item.modelData.main
                    open: root.opened === item.modelData.name
                    note: (item.modelData.waiting ? item.modelData.waiting + " waiting" : item.modelData.how) + (item.modelData.main ? ", used first" : "")
                    onPressed: root.opened = open ? "" : item.modelData.name
                }
                Fold {
                    shown: root.opened === item.modelData.name
                    Row {
                        x: 36; height: 44; spacing: 6
                        Button { anchors.verticalCenter: parent.verticalCenter; text: "Print a test page"; onPressed: root.act(["test", item.modelData.name]) }
                        Button { anchors.verticalCenter: parent.verticalCenter; visible: !item.modelData.main; text: "Use first"; onPressed: root.act(["default", item.modelData.name]) }
                        Button { anchors.verticalCenter: parent.verticalCenter; visible: item.modelData.waiting > 0; text: "Cancel all"; onPressed: root.act(["clear", item.modelData.name]) }
                        Button { anchors.verticalCenter: parent.verticalCenter; text: "Remove"; onPressed: root.act(["remove", item.modelData.name]) }
                    }
                }
            }
        }
    }
    Group {
        title: "Near you"
        Repeater {
            model: root.near
            Row36 {
                required property var modelData
                readonly property bool had: root.mine.some(p => p.name === modelData[0].replace(/[^A-Za-z0-9_-]+/g, "_").replace(/^_+|_+$/g, ""))
                icon: "print"
                title: modelData[0]
                note: had ? "Added" : root.adding === modelData[1] ? "Adding" : root.failed === modelData[1] ? "Didn't work" : "Add"
                onPressed: if (!had) root.add(modelData[0], modelData[1])
            }
        }
        Row36 { icon: "search"; title: root.looking ? "Looking for printers" : root.near.length ? "Look again" : "Found none on this wifi, look again"; onPressed: if (!root.looking) root.look() }
        Item {
            width: parent.width; height: 44
            Field { id: address; x: 10; width: parent.width - 96; anchors.verticalCenter: parent.verticalCenter; hint: "Or its address, like 192.168.1.20"; onAccepted: put.pressed() }
            Button {
                id: put
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                readonly property string where: /:\/\//.test(address.text) ? address.text : "ipp://" + address.text.trim() + "/ipp/print"
                text: root.adding === where ? "Adding" : root.failed === where ? "Try again" : "Add"
                onPressed: if (address.text.trim()) root.add("Printer " + address.text.trim(), where)
            }
        }
    }
}
