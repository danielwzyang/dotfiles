import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    property var it: ({})
    property int updates: -1
    property string looking: ""
    spacing: 20
    function refresh() { Run.script("system", ["about"], said => it = Run.table(said)); }
    function gb(bytes) { return Math.round(bytes / 1e9) + " GB"; }
    Component.onCompleted: refresh()
    Group {
        Option {
            title: "This laptop's name"
            note: "What others see on wifi and bluetooth"
            Field { id: name; width: 180; text: root.it.host ?? ""; onAccepted: Run.go(["hostnamectl", "set-hostname", text], () => root.refresh()) }
            Button { visible: name.text !== (root.it.host ?? "") && !!name.text; text: "Save"; onPressed: name.accepted() }
        }
        Option {
            title: "Updates"
            note: root.looking || (root.updates < 0 ? "For fedora and your apps" : root.updates ? root.updates + (root.updates === 1 ? " is ready" : " are ready") : "Everything is up to date")
            Button { visible: root.updates > 0; text: "Install in a terminal"; strong: true; onPressed: Quickshell.execDetached(["bash", Quickshell.shellPath("svc/system.sh"), "upgrade"]) }
            Button {
                text: "Look"
                enabled: root.looking !== "Looking"
                opacity: enabled ? 1 : 0.4
                onPressed: { root.looking = "Looking"; Run.script("system", ["updates"], (said, code) => { root.looking = code ? "Couldn't look, is the internet on?" : ""; if (!code) root.updates = +said; }); }
            }
        }
    }
    Group {
        Option {
            title: "Storage"
            note: root.it.size ? root.gb(root.it.size - root.it.used) + " free of " + root.gb(root.it.size) : ""
            Rectangle {
                width: 200; height: 4; radius: 2; color: Theme.track
                Rectangle { readonly property real full: root.it.size ? root.it.used / root.it.size : 0; width: parent.width * full; height: 4; radius: 2; color: full > .9 ? Theme.warn : Theme.accent }
            }
        }
        Repeater {
            model: [["Laptop", "model"], ["Processor", "processor"], ["Memory", "memory"], ["System", "system"], ["Kernel", "kernel"], ["Windows by", "hyprland", "Hyprland "], ["Shell", "shell", "pashell, "]]
            Option {
                required property var modelData
                height: 36
                visible: !!root.it[modelData[1]]
                title: modelData[0]
                Label { text: (parent.parent.modelData[2] ?? "") + (root.it[parent.parent.modelData[1]] ?? ""); color: Theme.subtle }
            }
        }
    }
}
