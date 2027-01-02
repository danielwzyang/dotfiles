import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."
import "../ui"
import "../svc"

Column {
    spacing: 20
    Group { Option { title: "Bluetooth"; note: Sys.adapter ? "" : "No bluetooth found"; Toggle { on: Sys.bluetooth; onPressed: Sys.toggleBluetooth() } } }
    Group { visible: Sys.bluetooth; title: "Devices"; BlueList {} }
}
