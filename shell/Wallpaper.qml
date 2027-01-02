import QtQuick
import Quickshell
import Quickshell.Wayland
import "ui"
import "svc"

// under everything. without one there is no window at all, hyprland's own background is black
Variants {
    model: Prefs.wallpaper ? Quickshell.screens : []
    PanelWindow {
        id: root
        required property var modelData
        screen: modelData
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: Theme.black
        mask: Region {}
        WlrLayershell.namespace: "rice-wallpaper"
        WlrLayershell.layer: WlrLayer.Background
        Paper { anchors.fill: parent; path: Prefs.wallpaper }
    }
}
