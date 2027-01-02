import QtQuick
import "."

// where a window can go: small screens, and every part of one is a button. parts are "x,y,width,height" in twelfths
Card {
    id: root

    readonly property var layouts: [
        ["0,0,6,12", "6,0,6,12"], ["0,0,8,12", "8,0,4,12"], ["0,0,4,12", "4,0,8,12"],
        ["0,0,4,12", "4,0,4,12", "8,0,4,12"], ["0,0,6,12", "6,0,6,6", "6,6,6,6"], ["0,0,6,6", "6,0,6,6", "0,6,6,6", "6,6,6,6"]]
    readonly property var all: layouts.reduce((list, parts, n) => list.concat(parts.map((p, i) => ({ n, i }))), [])
    property int current: -1 // with the keys
    signal pick(var parts, int index)
    signal cancel()
    property alias hovered: over.hovered

    implicitWidth: 3 * 116 + 2 * 8 + 16
    focus: true
    HoverHandler { id: over }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) cancel();
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) current = (current + 1) % all.length;
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) current = (current + all.length - (current < 0 ? 0 : 1)) % all.length;
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Up) {
            const n = ((current < 0 ? e.key === Qt.Key_Down ? -3 : 0 : all[current].n) + (e.key === Qt.Key_Down ? 3 : -3) + 6) % 6;
            current = all.findIndex(a => a.n === n);
        } else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && current >= 0) pick(layouts[all[current].n], all[current].i);
        else return;
        e.accepted = true;
    }

    Grid {
        columns: 3
        spacing: 8
        Repeater {
            model: root.layouts
            Item {
                id: layout
                required property var modelData
                required property int index
                width: 116; height: 72
                Repeater {
                    model: layout.modelData
                    Rectangle {
                        id: zone
                        required property string modelData
                        required property int index
                        readonly property var at: modelData.split(",").map(n => n / 12)
                        readonly property bool mine: root.all[root.current]?.n === layout.index && root.all[root.current]?.i === index
                        x: at[0] * layout.width + 1; y: at[1] * layout.height + 1
                        width: at[2] * layout.width - 2; height: at[3] * layout.height - 2
                        radius: 4
                        color: mouse.containsMouse || mine ? Theme.accent : Theme.hover
                        border { width: 1; color: mouse.containsMouse || mine ? Theme.accent : Theme.lineStrong }
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onEntered: root.current = -1; onClicked: root.pick(layout.modelData, zone.index) }
                    }
                }
            }
        }
    }
}
