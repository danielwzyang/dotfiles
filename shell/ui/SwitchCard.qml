import QtQuick
import "."

// alt+tab. windows: [{title, image, view}], view makes the live picture
Rectangle {
    id: root

    property var windows: []
    property int current: 0
    property Component preview: null
    property int most: 5 // next to each other
    signal pick(int index)

    color: Theme.raised
    border { width: 1; color: Theme.lineStrong }
    radius: Theme.r3
    implicitWidth: grid.width + 16
    implicitHeight: grid.height + 16

    Rectangle {
        x: 8 + root.current % Math.max(1, grid.columns) * 260
        y: 8 + Math.floor(root.current / Math.max(1, grid.columns)) * 200
        width: 256; height: 196
        radius: Theme.r2
        color: Theme.press
        Behavior on x { enabled: root.opacity === 1; NumberAnimation { duration: Theme.fast; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        Behavior on y { enabled: root.opacity === 1; NumberAnimation { duration: Theme.fast; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
    }
    Grid {
        id: grid
        x: 8; y: 8
        columns: Math.min(root.most, root.windows.length)
        spacing: 4
        Repeater {
            model: root.windows
            Press {
                id: item
                required property var modelData
                required property int index
                width: 256; height: 196
                radius: Theme.r2
                readonly property bool mine: index === root.current
                hoverable: !mine
                onPressed: root.pick(index)

                Rectangle {
                    x: 8; y: 8; width: 240; height: 150
                    radius: Theme.r1
                    color: Theme.bg
                    clip: true
                    Loader {
                        anchors.fill: parent
                        sourceComponent: root.preview
                        property var window: item.modelData
                    }
                }
                Image { x: 10; y: 166; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: item.modelData.image }
                Label { x: 38; y: 166; width: 208; height: 20; text: item.modelData.title; font.pixelSize: Theme.small; color: item.mine ? Theme.fg : Theme.muted }
            }
        }
    }
}
