import QtQuick
import "."

Card {
    id: root

    property var entries: []
    property Component thumbnail
    readonly property var results: entries.filter(e => e.title.toLowerCase().includes(field.text.toLowerCase()))
    signal pick(string id)
    signal remove(string id)
    signal cancel()

    implicitWidth: 520
    Component.onCompleted: field.forceActiveFocus()
    onResultsChanged: list.currentIndex = results.length ? 0 : -1

    Item {
        width: parent.width; height: 44
        Ic { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; color: Theme.subtle }
        TextInput {
            id: field
            anchors { fill: parent; leftMargin: 44; rightMargin: clear.width + 16 }
            clip: true
            focus: true
            verticalAlignment: TextInput.AlignVCenter
            font { family: Theme.font; pixelSize: Theme.large }
            color: Theme.fg
            selectionColor: Theme.accentBg
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onEscapePressed: root.cancel()
            onAccepted: if (root.results[list.currentIndex]) root.pick(root.results[list.currentIndex].id)
        }
        Label { visible: !field.text; x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Search clipboard"; color: Theme.subtle; font.pixelSize: Theme.large }
        Button {
            id: clear
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: root.entries.length > 0
            text: "Clear all"
            onPressed: root.remove("")
        }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 8 }
    Item { // so the scrollbar can sit on it
        width: parent.width; height: 320
        ListView {
            id: list
            width: parent.width; height: 320
            model: root.results
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: Theme.fast
            delegate: Row36 {
                id: row
                required property var modelData
                required property int index
                width: list.width; height: 40
                open: index === list.currentIndex
                icon: modelData.image && root.thumbnail ? "" : "clipboard"
                title: modelData.title
                spare: 32
                onPressed: root.pick(modelData.id)
                Loader {
                    x: 6; y: 8; width: 24; height: 24
                    property string number: row.modelData.id
                    sourceComponent: row.modelData.image && root.thumbnail ? root.thumbnail : null
                }
                Press {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28
                    Ic { anchors.centerIn: parent; name: "x"; size: 14 }
                    onPressed: root.remove(row.modelData.id)
                }
            }
            Label { visible: !list.count; anchors.centerIn: parent; text: field.text ? "Nothing found" : "Clipboard is empty"; color: Theme.subtle }
        }
        Scroll { of: list }
    }
}
