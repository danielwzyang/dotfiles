import QtQuick
import "."

// pick one of a few, the highlight slides to it. options: [[value, name], ...]
Rectangle {
    id: root
    property var options: []
    property var value
    signal picked(var to)

    readonly property Item chosen: { buttons.count; return buttons.itemAt(options.findIndex(o => o[0] === value)); }
    property bool slides: false // only after a press, not while it opens

    width: row.implicitWidth + 4; height: 32
    radius: Theme.r2
    color: Theme.bg
    border { width: 1; color: Theme.line }
    Rectangle {
        visible: !!root.chosen
        x: 2 + (root.chosen?.x ?? 0); y: 2
        width: root.chosen?.width ?? 0; height: 28
        radius: Theme.r1
        color: Theme.press
        Behavior on x { enabled: root.slides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        Behavior on width { enabled: root.slides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
    }
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            id: buttons
            model: root.options
            Press {
                required property var modelData
                readonly property bool mine: modelData[0] === root.value
                width: name.implicitWidth + 24; height: 28
                hoverable: !mine
                onPressed: { root.slides = true; root.picked(modelData[0]); }
                Label {
                    id: name
                    anchors.centerIn: parent
                    text: parent.modelData[1]
                    color: parent.mine ? Theme.fg : Theme.muted
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                }
            }
        }
    }
}
