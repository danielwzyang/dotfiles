import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import "ui"
import "svc"

PanelWindow {
    id: root
    property bool sample: false
    visible: sample || (warning.discharging && warning.shown > 0)
    anchors { right: true; bottom: true }
    margins { right: 12; bottom: 12 }
    exclusionMode: ExclusionMode.Normal
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "rice-battery"
    WlrLayershell.layer: WlrLayer.Overlay

    Warning {
        id: warning
        discharging: Sys.hasBattery && Sys.battery.ready && UPower.onBattery && !Sys.charging
        charge: Sys.charge
    }
    BatteryCard {
        id: card
        level: root.sample ? 15 : warning.shown
        onDismiss: { if (root.sample) root.sample = false; else warning.shown = 0; }
    }
    IpcHandler {
        target: "battery"
        function sample(): void { root.sample = true; }
        function close(): void { root.sample = false; }
    }
}
