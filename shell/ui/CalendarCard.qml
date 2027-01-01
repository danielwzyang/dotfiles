import QtQuick
import "."

Card {
    id: root

    property date now: new Date()
    property int shift: 0 // months away from this one
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + shift, 1)
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()

    implicitWidth: 296

    Item {
        width: parent.width; height: 36
        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(root.first, "MMMM yyyy"); font.weight: Font.DemiBold }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Press { width: 32; height: 32; onPressed: root.shift--; Ic { anchors.centerIn: parent; name: "chevron-left" } }
            Press { width: 32; height: 32; onPressed: root.shift++; Ic { anchors.centerIn: parent; name: "chevron-right" } }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: ["S", "M", "T", "W", "T", "F", "S"]
            Label { required property string modelData; width: 40; height: 28; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.subtle; font.pixelSize: Theme.small }
        }
        Repeater {
            model: 42 // always six weeks, so the card keeps its size
            Item {
                required property int index
                readonly property int day: index - root.first.getDay() + 1
                readonly property bool today: root.shift === 0 && day === root.now.getDate()
                width: 40; height: 32
                Rectangle { visible: parent.today; anchors.centerIn: parent; width: 32; height: 28; radius: Theme.r1; color: Theme.fg }
                Label {
                    anchors.centerIn: parent
                    text: parent.day > 0 && parent.day <= root.days ? parent.day : ""
                    color: parent.today ? Theme.bg : Theme.fg
                    font { weight: parent.today ? Font.DemiBold : Font.Normal; features: ({ "tnum": 1 }) }
                }
            }
        }
    }
}
