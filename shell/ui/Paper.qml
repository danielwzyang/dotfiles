import QtQuick
import QtQuick.Window
import "."

// the wallpaper. a new one fades in over the one before, which then loads the same picture under it
Item {
    id: root
    property string path
    property string coming
    property string shown
    onPathChanged: if (path) coming = path
    Component.onCompleted: coming = path
    function url(path) { return path ? "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; }
    component Picture: Image { anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio) }
    Picture { source: root.width > 0 ? root.url(root.shown) : ""; onStatusChanged: if (status === Image.Ready && root.shown === root.coming) root.coming = "" }
    Picture {
        id: next
        source: root.width > 0 ? root.url(root.coming) : ""
        opacity: 0
        onStatusChanged: if (status === Image.Ready) fade.restart(); else opacity = 0
        NumberAnimation { id: fade; target: next; property: "opacity"; from: 0; to: 1; duration: Theme.zoom; onFinished: root.shown = root.coming }
    }
}
