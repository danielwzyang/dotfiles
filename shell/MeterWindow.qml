import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "ui"
import "svc"

PanelWindow {
    id: root
    visible: hide.running
    anchors.bottom: true
    margins.bottom: 16
    exclusionMode: ExclusionMode.Normal
    implicitWidth: meter.implicitWidth
    implicitHeight: meter.implicitHeight
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "rice-meter"
    WlrLayershell.layer: WlrLayer.Overlay

    Timer { id: hide; interval: 1500 }
    Meter { id: meter }
    function showLevel(icon, value) {
        meter.icon = icon;
        meter.value = value;
        hide.restart();
    }
    Connections { target: Sys; function onLevel(icon, value) { root.showLevel(icon, value); } }
    IpcHandler { target: "meter"; function sample(): void { root.showLevel("volume-2", .65); } }
    GlobalShortcut { name: "volume-up"; description: "Volume up"; onPressed: Sys.soundKey(1) }
    GlobalShortcut { name: "volume-down"; description: "Volume down"; onPressed: Sys.soundKey(-1) }
    GlobalShortcut { name: "volume-mute"; description: "Mute"; onPressed: Sys.soundKey(0) }
    GlobalShortcut { name: "mic-mute"; description: "Mute microphone"; onPressed: Sys.micKey() }
    GlobalShortcut { name: "media-toggle"; description: "Play or pause"; onPressed: Media.press("toggle") }
    GlobalShortcut { name: "media-next"; description: "Next song"; onPressed: Media.press("next") }
    GlobalShortcut { name: "media-previous"; description: "Song before"; onPressed: Media.press("previous") }
    GlobalShortcut { name: "brightness-up"; description: "Brightness up"; onPressed: Sys.lightKey(1) }
    GlobalShortcut { name: "brightness-down"; description: "Brightness down"; onPressed: Sys.lightKey(-1) }
}
