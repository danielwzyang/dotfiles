import QtQuick
import "."

// a setting: its name, what it does, and its control on the right
Item {
    id: root
    default property alias control: slot.data
    property string title
    property string note

    width: parent ? parent.width : 400
    height: note ? 56 : 44

    Column {
        anchors { left: parent.left; leftMargin: 10; right: slot.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; text: root.title }
        Label { visible: !!root.note; width: parent.width; text: root.note; color: Theme.subtle; font.pixelSize: Theme.small }
    }
    Row {
        id: slot
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 6
    }
}
