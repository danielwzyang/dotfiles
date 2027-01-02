import QtQuick
import "."

// what a right press on an app in the bar opens
Card {
    id: root

    property string name
    property var windows: [] // titles, only shown when there is more than one
    property bool running: false
    property bool pinned: false
    property bool canMinimize: false
    property bool canStay: false // one window, that can stay above the others
    property bool stays: false
    signal pick(string what)
    signal pickWindow(int index)

    implicitWidth: 240

    Repeater {
        model: root.windows.length > 1 ? root.windows : []
        Row36 {
            required property string modelData
            required property int index
            icon: "app-window"
            title: modelData
            onPressed: root.pickWindow(index)
        }
    }
    Item { visible: root.windows.length > 1; width: 1; height: 4 }
    Rectangle { visible: root.windows.length > 1; width: parent.width; height: 1; color: Theme.line }
    Item { visible: root.windows.length > 1; width: 1; height: 4 }

    Row36 { icon: root.running ? "plus" : "play"; title: root.running ? "New window" : "Open " + root.name; onPressed: root.pick("open") }
    Row36 { icon: root.pinned ? "pin-off" : "pin"; title: root.pinned ? "Unpin from the taskbar" : "Pin to the taskbar"; onPressed: root.pick("pin") }
    Row36 { visible: root.canStay; icon: root.stays ? "check" : "squares"; title: root.stays ? "Kept on top" : "Keep on top"; onPressed: root.pick("top") }
    Row36 { visible: root.canMinimize; icon: "subtract"; title: root.windows.length > 1 ? "Minimize all" : "Minimize"; onPressed: root.pick("minimize") }
    Row36 { visible: root.running; icon: "x"; title: root.windows.length > 1 ? "Close all" : "Close"; onPressed: root.pick("close") }
}
