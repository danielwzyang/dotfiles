import QtQuick
import "."

// how far down a list is, next to it: Scroll { of: list }. shows while it moves and under the mouse, and can be dragged
Item {
    id: root
    required property Flickable of
    readonly property real most: of.contentHeight - of.height
    parent: of.parent
    x: of.x + of.width - width; y: of.y
    width: 10; height: of.height; z: 9
    visible: most > 1
    Rectangle {
        id: thumb
        anchors.right: parent.right; anchors.rightMargin: 2
        y: root.most > 0 ? (root.height - height) * Math.max(0, Math.min(1, (root.of.contentY - root.of.originY) / root.most)) : 0
        width: grab.containsMouse || grab.pressed ? 6 : 3; radius: width / 2
        height: Math.max(28, root.height * root.height / Math.max(1, root.of.contentHeight))
        color: grab.pressed ? Theme.muted : Theme.faint
        opacity: root.of.moving || grab.containsMouse || grab.pressed || linger.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.slow } }
        Behavior on width { NumberAnimation { duration: Theme.fast } }
    }
    Timer { id: linger; interval: 700 }
    Connections { target: root.of; function onContentYChanged() { linger.restart(); } function onContentHeightChanged() { linger.restart(); } }
    MouseArea {
        id: grab
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        property real at
        onPressed: e => at = e.y >= thumb.y && e.y <= thumb.y + thumb.height ? e.y - thumb.y : thumb.height / 2
        onPositionChanged: e => { if (pressed) root.of.contentY = root.of.originY + root.most * Math.max(0, Math.min(1, (e.y - at) / (root.height - thumb.height))); }
    }
}
