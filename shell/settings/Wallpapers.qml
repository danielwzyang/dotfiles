import QtQuick
import Quickshell
import "../ui"
import "../svc"

// the pictures you have, for the display page
Group {
    id: root
    property var found: []
    readonly property var all: !found.length ? [] : ["", ...(Prefs.wallpaper && !found.includes(Prefs.wallpaper) ? [Prefs.wallpaper] : []), ...found.slice(1)]
    title: "Wallpaper"
    Paper { id: paper; visible: false; width: 0; height: 0 }
    Component.onCompleted: Run.script("system", ["pictures"], said => found = ["", ...said.split("\n").filter(Boolean)])
    Option {
        title: "From your Pictures and Downloads"
        note: "Or any other picture, also with a right click in Files"
        Button { text: "Choose a picture"; onPressed: Run.go(["python3", Quickshell.shellPath("svc/pick.py"), "Choose a wallpaper"], got => { if (got.trim()) Prefs.useWallpaper(got.trim()); }) }
    }
    Item {
        width: parent.width; height: Math.min(grid.contentHeight, 292) + 4
        GridView {
            id: grid
            x: 4; y: 4; width: parent.width - 8; height: parent.height - 4
            cellWidth: Math.floor(width / 4); cellHeight: Math.round(cellWidth * .625) + 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.all
            delegate: Item {
                id: one
                required property string modelData
                readonly property bool mine: Prefs.wallpaper === modelData
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors { fill: parent; margins: 4 }
                    color: Theme.black
                    Image { id: small; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 320; source: one.modelData ? paper.url(one.modelData) : ""; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.slow } } }
                    Label { visible: !one.modelData; anchors.centerIn: parent; text: "Black"; color: Theme.muted; font.pixelSize: Theme.small }
                    Rectangle { anchors.fill: parent; anchors.margins: one.mine ? -2 : 0; color: "transparent"; border { width: one.mine ? 2 : 1; color: one.mine ? Theme.accent : over.containsMouse ? Theme.muted : Theme.lineStrong } }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: Prefs.wallpaper = one.modelData }
                }
            }
        }
        Scroll { of: grid }
    }
}
