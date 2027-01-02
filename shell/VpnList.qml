import QtQuick
import "ui"
import "svc"

Column {
    width: parent ? parent.width : 300
    Repeater {
        model: Vpn.all
        Row36 {
            required property var modelData
            icon: "shield"
            title: modelData.name
            on: modelData.on
            note: Vpn.busy === modelData.id ? (on ? "Stopping" : "Connecting") : on ? "Connected" : Vpn.failed === modelData.id ? "Didn't connect" : ""
            onPressed: Vpn.press(modelData.id)
        }
    }
}
