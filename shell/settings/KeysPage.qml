import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."
import "../ui"
import "../svc"

Column {
    id: root
    spacing: 20
    property string mods: "SUPER"
    property string why
    Group {
        Option {
            title: "Caps Lock key"
            Choice { options: [["escape", "Esc"], ["normal", "Caps Lock"]]; value: Desk.values.caps; onPicked: to => Desk.set("caps", to) }
        }
        Option {
            title: "Holding a key"
            note: "How soon and how fast it repeats"
            Choice { options: [["slow", "Slow"], ["normal", "Normal"], ["fast", "Fast"]]; value: Desk.values.hold; onPicked: to => Desk.set("hold", to) }
        }
    }
    Group {
        title: "Your own"
        Repeater {
            model: Own.mine
            Option {
                required property var modelData
                title: Apps.entry(modelData[1])?.name ?? modelData[1]
                note: modelData[0].replace("SUPER", "Super").replace("SHIFT", "Shift").replace("CTRL", "Ctrl").replace("ALT", "Alt").replace(/ \+/g, "")
                Button { text: "Remove"; onPressed: Own.remove(parent.parent.modelData[0]) }
            }
        }
        Option {
            title: "Open an app"
            note: root.why || "Pick the keys, then the app"
            Choice { options: [["SUPER", "Super"], ["SUPER + SHIFT", "Super Shift"], ["CTRL + ALT", "Ctrl Alt"]]; value: root.mods; onPicked: to => { root.mods = to; root.why = ""; } }
            Field { id: key; anchors.verticalCenter: parent.verticalCenter; width: 44; hint: "B"; wrong: !!root.why; onEdited: { text = text.slice(-1).toUpperCase(); root.why = text ? Own.why(root.mods, text) : ""; } }
        }
        Drop {
            title: "App"
            empty: "Choose"
            search: true
            options: Apps.apps.map(e => [e.id, e.name, Apps.image(e.id)])
            onPicked: to => { root.why = Own.why(root.mods, key.text); if (root.why) return; Own.add(root.mods, key.text, to); key.text = ""; }
        }
    }
    Repeater {
        model: [
            ["Windows", [["Switch windows", "Alt Tab"], ["Fill the screen", "Super ↑"], ["Side by side", "Super ← →"], ["Make it small, then minimize", "Super ↓"], ["Window layouts", "Super Z"], ["Keep it on top", "Super T"], ["Show the desktop", "Super D"], ["Close", "Super Q"]]],
            ["Workspaces", [["See all of them", "Super Tab"], ["Go to one", "Super 1 - 4"], ["Move a window there", "Super Shift 1 - 4"]]],
            ["Screenshots", [["Area, window or screen", "Super Shift S"], ["Whole screen at once", "Shift Print"], ["Record the screen", "Super Shift R"], ["Copy it", "Ctrl C"], ["Save it", "Ctrl S"], ["Copy the text in it", "Ctrl T"]]],
            ["Everything else", [["Search", "Super"], ["Clipboard history", "Super V"], ["Emoji", "Super ."], ["Terminal over everything", "Super `"], ["Files", "Super E"], ["Settings", "Super I"], ["Second screen", "Super P"], ["Lock", "Super L"], ["Task manager", "Ctrl Shift Esc"]]]]
        Group {
            id: group
            required property var modelData
            title: modelData[0]
            Repeater {
                model: group.modelData[1]
                Option {
                    id: line
                    required property var modelData
                    height: 36
                    title: modelData[0]
                    Repeater {
                        model: line.modelData[1].replace("1 - 4", "1-4").split(" ")
                        Rectangle {
                            required property string modelData
                            width: Math.max(24, key.implicitWidth + 14); height: 24; radius: Theme.r1
                            color: Theme.raised
                            border { width: 1; color: Theme.line }
                            Label { id: key; anchors.centerIn: parent; text: parent.modelData.replace("1-4", "1 to 4"); color: Theme.muted; font.pixelSize: Theme.small }
                        }
                    }
                }
            }
        }
    }
}
