import QtQuick
import Quickshell
import "../ui"
import "../svc"

Group {
    Option {
        title: "Text size"
        note: "For files, Firefox and most other apps"
        Choice { options: [["1", "Normal"], ["1.15", "Large"], ["1.3", "Larger"]]; value: Desk.values.text; onPicked: to => Desk.set("text", to) }
    }
    Option {
        title: "Pointer size"
        Choice { options: [["24", "Normal"], ["32", "Large"], ["48", "Larger"]]; value: Desk.values.pointer; onPicked: to => Desk.set("pointer", to) }
    }
    Option { title: "Animations"; note: "Off, everything is there at once"; Toggle { on: Desk.values.still !== "1"; onPressed: Desk.set("still", on ? "1" : "0") } }
}
