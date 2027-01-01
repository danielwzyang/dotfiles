import QtQuick
import "."
import "icons.js" as Icons

// a lucide icon in any color
Image {
    property string name
    property color color: Theme.muted
    property int size: 16

    width: size
    height: size
    sourceSize: Qt.size(size * 2, size * 2)
    source: name ? "data:image/svg+xml;utf8," + encodeURIComponent(
        "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='rgb("
        + [color.r, color.g, color.b].map(c => Math.round(c * 255)).join(",")
        + ")' stroke-width='1.75' stroke-linecap='round' stroke-linejoin='round'>" + (Icons.paths[name] || "") + "</svg>") : ""
}
