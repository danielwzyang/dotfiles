import QtQuick
import "."

// one line of a list: icon, name, a quiet note on the right
Press {
    id: root

    property string icon
    property string image
    property string title
    property string note
    property bool on: false
    property int spare: 0 // room kept on the right for something else

    width: parent ? parent.width : 300
    height: Theme.row

    Ic {
        visible: !root.image
        x: root.height > 36 ? 12 : 10; anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: root.on ? Theme.accent : Theme.muted
    }
    Image {
        visible: !!root.image
        x: 8; anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24
        sourceSize: Qt.size(48, 48)
        source: root.image
    }
    Label {
        anchors { left: parent.left; leftMargin: root.image || root.height > 36 ? 42 : 36; right: note.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        text: root.title
    }
    Label {
        id: note
        anchors { right: parent.right; rightMargin: 10 + root.spare; verticalCenter: parent.verticalCenter }
        text: root.note
        color: Theme.subtle
        font.pixelSize: Theme.small
    }
}
