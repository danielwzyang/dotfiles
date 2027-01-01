import QtQuick
import "."

Press {
    id: root
    property string text
    property bool strong: false

    width: label.implicitWidth + 24; height: 32
    color: strong ? Theme.fg : hovered ? Theme.press : Theme.hover
    Label { id: label; anchors.centerIn: parent; text: root.text; color: root.strong ? Theme.bg : Theme.fg; font.weight: Font.Medium }
}
