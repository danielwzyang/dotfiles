import QtQuick
import Quickshell
import Quickshell.Wayland
import "ui"
import "svc"

// comes up for a moment when a usb stick is plugged in. later it's under the icon in the bar
PanelWindow {
    id: root
    property bool blocked: false // something else is open there, or it's locked
    property bool shown: false
    visible: shown && !blocked && Drives.drives.length > 0
    anchors { right: true; bottom: true }
    margins { right: 8; bottom: 8 }
    exclusionMode: ExclusionMode.Normal
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "rice-drive"
    WlrLayershell.layer: WlrLayer.Overlay

    onBlockedChanged: if (blocked) shown = false
    Connections { target: Drives; function onPlugged() { if (!root.blocked) { root.shown = true; gone.restart(); } } }
    Timer { id: gone; interval: 8000; onTriggered: if (!card.hovered && !Drives.ejecting) root.shown = false; else restart() }

    DriveCard {
        id: card
        drives: Drives.drives
        ejecting: Drives.ejecting
        wrong: Drives.wrong
        why: Drives.why
        onOpen: dev => { Drives.open(dev); gone.restart(); }
        onEject: dev => Drives.eject(dev)
    }
}
