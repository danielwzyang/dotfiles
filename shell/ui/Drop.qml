import QtQuick
import "."

// a setting with many choices: what it is now on the right, all of them unfold under it. options: [[value, name, image], ...]
Column {
    id: root
    property string title
    property string note
    property var options: []
    property string value
    property bool search: false
    property string empty: "Not set"
    property bool ready: true // false while it still looks
    property bool open: false
    signal picked(string to)
    readonly property var mine: options.find(o => o[0] === value)
    readonly property var fits: {
        const words = search ? find.text.toLowerCase().split(/\s+/).filter(Boolean) : [];
        return options.filter(o => words.every(w => o[1].toLowerCase().includes(w)));
    }
    width: parent ? parent.width : 400
    onOpenChanged: if (open) { find.text = ""; if (search) Qt.callLater(find.focusIt); list.positionViewAtIndex(Math.max(0, options.indexOf(mine)), ListView.Center); }

    Press {
        width: parent.width; height: root.note ? 56 : 44
        onPressed: root.open = !root.open
        Column {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 2
            Label { text: root.title }
            Label { visible: !!root.note; text: root.note; color: Theme.subtle; font.pixelSize: Theme.small }
        }
        Row {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 8
            Image { visible: !!root.mine?.[2]; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: root.mine?.[2] ?? "" }
            Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, root.width / 2); text: root.mine?.[1] ?? (root.value || (root.ready ? root.empty : "")); color: Theme.muted }
            Ic { anchors.verticalCenter: parent.verticalCenter; name: "chevron-down"; size: 14; rotation: root.open ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } } }
        }
    }
    Fold {
        shown: root.open
        Field { id: find; visible: root.search; x: 10; width: parent.width - 20; hint: "Search"; onAccepted: if (root.fits.length) { root.open = false; root.picked(root.fits[0][0]); } }
        Item { visible: root.search; width: 1; height: 6 }
        Item {
            width: parent.width; height: list.height
            ListView {
                id: list
                width: parent.width; height: Math.min(contentHeight, 252)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.fits
                delegate: Row36 {
                    required property var modelData
                    width: list.width
                    on: modelData[0] === root.value
                    icon: on ? "check" : ""
                    title: modelData[1]
                    onPressed: { root.open = false; root.picked(modelData[0]); }
                }
            }
            Scroll { of: list }
        }
        Label { visible: !root.fits.length; x: 10; height: 40; text: root.search ? "Nothing found" : "No app for this"; color: Theme.subtle }
        Item { width: 1; height: 6 }
    }
}
