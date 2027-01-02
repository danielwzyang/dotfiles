import QtQuick
import "."
import "icons.js" as Icons

// an icon in any color, see icons.js
Image {
    property string name
    property color color: Theme.muted
    property int size: 18

    width: size
    height: size
    sourceSize: Qt.size(size * 2, size * 2)
    source: name ? "data:image/svg+xml;utf8," + encodeURIComponent(
        "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20' viewBox='0 0 20 20' fill='rgb("
        + [color.r, color.g, color.b].map(c => Math.round(c * 255)).join(",") + ")'>"
        // a weak wifi keeps the bars it doesn't have, only dim
        + (/^wifi-\d/.test(name) ? "<path opacity='.35' d='" + Icons.paths.wifi + "'/>" : "")
        + "<path d='" + (Icons.paths[name] || "") + "'/></svg>") : ""
}
