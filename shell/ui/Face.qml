import QtQuick
import Quickshell.Widgets
import "."

// someone's picture in a circle, or their first letter
ClippingRectangle {
    id: root
    property string picture
    property string name
    property real size: 72
    width: size; height: size; radius: size / 2
    color: Theme.raised
    Label { visible: image.status !== Image.Ready; anchors.centerIn: parent; text: root.name.charAt(0).toUpperCase(); color: Theme.muted; font { pixelSize: root.size * .4; weight: Font.Medium } }
    Image { id: image; anchors.fill: parent; cache: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.size * 2, root.size * 2); source: root.picture }
}
