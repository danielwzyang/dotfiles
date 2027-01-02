import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."
import "../ui"
import "../svc"

Column {
    spacing: 20
    Component.onCompleted: Power.refresh()
    Timer { running: true; repeat: true; interval: 60000; onTriggered: Power.refresh() }
    Group {
        Option { title: Sys.batteryText; note: Sys.hasBattery && Sys.battery.healthSupported ? "Holds " + Math.round(Sys.battery.healthPercentage) + "% of what it did new" : ""; Ic { name: Sys.batteryIcon; size: 20; color: Theme.charge(Sys.batteryLevel) } }
        Option {
            title: "Mode"
            Choice {
                options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Fast"]]
                value: PowerProfiles.profile
                onPicked: to => PowerProfiles.profile = to
            }
        }
        Option { visible: Sys.canCare; title: "Stop charging at 80%"; note: "Keeps the battery good for longer"; Toggle { on: Sys.care; onPressed: Sys.setCare(!Sys.care) } }
        Option { title: "Lock the screen"; note: "After 10 minutes, and when you close the lid"; Button { text: "Lock now"; onPressed: Sys.power("lock") } }
        Option { visible: Sys.hasBattery; title: "Sleep"; note: "After 15 minutes on battery, unless something plays or \"Stay awake\" is on"; Button { text: "Sleep now"; onPressed: Sys.power("suspend") } }
    }
    Group {
        visible: Power.points.length > 1
        title: "The last day, blue is charging"
        Graph { points: Power.points; onPointsChanged: now = new Date() }
    }
    Group {
        visible: Power.since >= 0
        title: "Kept it busy since you unplugged it"
        Label { visible: !Power.apps.length; text: "Comes in a few minutes"; color: Theme.subtle; leftPadding: 10; height: 40 }
        Repeater {
            model: Power.apps
            Item {
                required property var modelData
                width: parent.width; height: 44
                Image { visible: !!modelData.image; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; sourceSize: Qt.size(48, 48); source: modelData.image }
                Ic { visible: !modelData.image; x: 11; anchors.verticalCenter: parent.verticalCenter; name: modelData.icon }
                Label { x: 42; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 260; text: modelData.name }
                Rectangle {
                    anchors { right: part.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 140; height: 4; radius: 2; color: Theme.track
                    Rectangle { width: Math.max(4, parent.width * modelData.share); height: 4; radius: 2; color: Theme.accent }
                }
                Label { id: part; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 34; horizontalAlignment: Text.AlignRight; text: Math.round(modelData.share * 100) + "%"; color: Theme.muted; font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
            }
        }
    }
}
