import QtQuick
import Quickshell
import "ui"

// the menu an app gives its tray icon, a menu inside it unfolds under its row
Column {
    id: root
    property var menu: null
    property int depth: 0
    signal done()

    width: parent ? parent.width : 300
    QsMenuOpener { id: opener; menu: root.menu }
    Repeater {
        model: opener.children
        Column {
            id: entry
            required property var modelData
            property bool out: false
            width: parent.width
            Item {
                visible: entry.modelData.isSeparator
                width: parent.width; height: 9
                Rectangle { y: 4; width: parent.width; height: 1; color: Theme.line }
            }
            Row36 {
                visible: !entry.modelData.isSeparator
                enabled: entry.modelData.enabled
                opacity: enabled ? 1 : 0.5
                icon: entry.modelData.checkState !== Qt.Unchecked ? "check" : ""
                title: entry.modelData.text.replace(/_(?=\S)/, "")
                note: entry.modelData.hasChildren ? (entry.out ? "Less" : "More") : ""
                onPressed: {
                    if (entry.modelData.hasChildren) { entry.out = !entry.out; return; }
                    entry.modelData.triggered();
                    root.done();
                }
            }
            Fold {
                shown: entry.out
                Loader {
                    x: 12; width: parent.width - 12
                    active: entry.modelData.hasChildren && root.depth < 4
                    Component.onCompleted: if (active) setSource("TrayMenu.qml", { menu: entry.modelData, depth: root.depth + 1 })
                    onLoaded: item.done.connect(root.done)
                }
            }
        }
    }
}
