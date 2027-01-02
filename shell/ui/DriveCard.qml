import QtQuick
import "."

// usb sticks: a press opens one, the button on the right makes it safe to take out
Card {
    id: root
    property var drives: [] // see ../svc/Drives.qml
    property string ejecting: ""
    property string wrong: ""
    property string why: ""
    property alias hovered: over.hovered
    signal open(string dev)
    signal eject(string dev)

    implicitWidth: 300
    HoverHandler { id: over }

    Repeater {
        model: root.drives
        Column {
            id: drive
            required property var modelData
            readonly property bool one: modelData.volumes.length === 1
            readonly property bool leaving: root.ejecting === modelData.dev
            function note(dev, size) { return root.wrong === dev ? root.why : size; }
            width: parent.width
            Row36 {
                id: line
                icon: "usb"
                title: drive.modelData.name
                note: drive.leaving ? "Finishing" : root.wrong === drive.modelData.dev ? root.why : drive.one ? drive.note(drive.modelData.volumes[0].dev, drive.modelData.size) : drive.modelData.volumes.length ? "" : "Can't be read"
                spare: 28
                hoverable: drive.one
                onPressed: if (drive.one && !drive.leaving) root.open(drive.modelData.volumes[0].dev)
                Press {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28
                    enabled: !root.ejecting
                    opacity: enabled ? 1 : 0.4
                    onPressed: root.eject(drive.modelData.dev)
                    Ic { anchors.centerIn: parent; name: "eject"; size: 16 }
                }
            }
            Repeater {
                model: drive.one ? [] : drive.modelData.volumes
                Row36 {
                    required property var modelData
                    title: modelData.name || "No name"
                    note: drive.note(modelData.dev, modelData.size)
                    onPressed: if (!drive.leaving) root.open(modelData.dev)
                }
            }
        }
    }
}
