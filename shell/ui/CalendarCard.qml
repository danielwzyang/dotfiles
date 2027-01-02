import QtQuick
import "."

Card {
    id: root

    property date now: new Date()
    property int shift: 0 // months away from this one
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + shift, 1)
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()

    implicitWidth: 296
    function go(by) {
        if (!by) return;
        shift += by;
        turn.from = by > 0 ? 24 : -24;
        slide.restart();
    }
    ParallelAnimation {
        id: slide
        NumberAnimation { id: turn; target: side; property: "x"; to: 0; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
        NumberAnimation { target: month; property: "opacity"; from: 0; to: 1; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
    }

    Item {
        width: parent.width; height: 36
        // a press on the name goes back to this month
        Press {
            width: name.implicitWidth + 20; height: 32
            anchors.verticalCenter: parent.verticalCenter
            hoverable: root.shift !== 0
            onPressed: root.go(-root.shift)
            Label { id: name; anchors.centerIn: parent; text: Qt.formatDate(root.first, "MMMM yyyy"); font.weight: Font.DemiBold }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Press { width: 32; height: 32; onPressed: root.go(-1); Ic { anchors.centerIn: parent; name: "chevron-left" } }
            Press { width: 32; height: 32; onPressed: root.go(1); Ic { anchors.centerIn: parent; name: "chevron-right" } }
        }
    }
    WheelHandler { property real far: 0; onWheel: e => { far += e.angleDelta.y; if (Math.abs(far) >= 120) { root.go(far > 0 ? -1 : 1); far = 0; } } }
    Grid {
        id: month
        columns: 7
        transform: Translate { id: side }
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
