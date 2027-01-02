import QtQuick
import "."

// results: [{id, name, image or icon, note}], best first
Card {
    id: root

    property var results: []
    property alias text: field.text
    property int current: 0
    property var mouse: null // where it was last
    signal launch(string id)
    signal close()

    onTextChanged: current = 0
    onResultsChanged: current = Math.max(0, Math.min(current, results.length - 1)) // files come a moment later
    function start() { current = 0; mouse = null; field.forceActiveFocus(); }
    implicitWidth: 520
    implicitHeight: 44 + 9 + 16 + 7 * 40

    Item {
        width: parent.width; height: 44
        Ic { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 18; color: Theme.subtle }
        TextInput {
            id: field
            anchors { fill: parent; leftMargin: 44; rightMargin: 12 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg
            selectionColor: Theme.accentBg
            font { family: Theme.font; pixelSize: Theme.large }
            focus: true
            Keys.onDownPressed: root.current = Math.min(root.current + 1, root.results.length - 1)
            Keys.onUpPressed: root.current = Math.max(root.current - 1, 0)
            Keys.onEscapePressed: root.close()
            onAccepted: if (root.results[root.current]) root.launch(root.results[root.current].id)
        }
        Label { visible: !field.text; x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Search apps, files and settings"; color: Theme.subtle; font.pixelSize: Theme.large }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 8 }
    Item {
        visible: root.results.length > 0
        width: parent.width; height: 7 * 40
        Rectangle {
            y: root.current * 40
            width: parent.width; height: 40
            radius: Theme.r1
            color: Theme.press
            Behavior on y { NumberAnimation { duration: 90; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        }
        Column {
            width: parent.width
            Repeater {
                model: 7 // always the same rows, new ones would flash while you type
                Row36 {
                    required property int index
                    readonly property var modelData: root.results[index] ?? ({})
                    visible: index < root.results.length
                    height: 40
                    image: modelData.image ?? ""
                    icon: modelData.icon ?? ""
                    title: modelData.name ?? ""
                    note: modelData.note || ""
                    hoverable: false
                    // not when it opens under a mouse that is only lying there
                    onMoved: at => {
                        if (root.mouse && (at.x !== root.mouse.x || at.y !== root.mouse.y)) root.current = index;
                        root.mouse = at;
                    }
                    onPressed: root.launch(modelData.id)
                }
            }
        }
    }
    Label { visible: !!field.text && !root.results.length; text: "Nothing found"; color: Theme.subtle; leftPadding: 12; height: 40 }
}
