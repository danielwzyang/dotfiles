import QtQuick
import "."

Card {
    id: root
    property string icon: "volume-2"
    property real value: 0
    implicitWidth: 260
    Slide { enabled: false; icon: root.icon; value: root.value }
}
