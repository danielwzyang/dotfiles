import QtQuick
import "."

// what it holds unfolds and folds away instead of popping in
Item {
    id: root
    default property alias content: column.data
    property bool shown: false

    width: parent ? parent.width : 300
    height: shown ? column.height : 0
    opacity: shown ? 1 : 0
    visible: shown || height > 0
    enabled: shown
    clip: true
    Behavior on height { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
    Behavior on opacity { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }

    Column { id: column; width: parent.width }
}
