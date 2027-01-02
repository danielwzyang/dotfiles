import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."
import "../ui"
import "../svc"

Column {
    spacing: 20
    Group {
        title: "Mouse"
        Speed { key: "mspeed" }
        Option { title: "Acceleration"; note: "A fast move goes further than a slow one"; Flip { key: "maccel" } }
        Option {
            title: "Scroll speed"
            Choice { options: [["0.5", "Slow"], ["1", "Normal"], ["2", "Fast"]]; value: Desk.values.mscroll; onPicked: to => Desk.set("mscroll", to) }
        }
        Option { title: "Natural scrolling"; note: "The page follows the wheel, like on a phone"; Flip { key: "mnatural" } }
        Option { title: "Left-handed"; note: "Swaps the left and right button"; Flip { key: "mleft" } }
    }
    Group {
        title: "Touchpad"
        Speed { key: "speed" }
        Option { title: "Natural scrolling"; note: "The page follows your fingers"; Flip { key: "natural" } }
        Option { title: "Tap to click"; note: "Two fingers is a right click"; Flip { key: "tap" } }
    }

    component Flip: Toggle { property string key; on: Desk.values[key] === "1"; onPressed: Desk.set(key, on ? "0" : "1") }
    component Speed: Option {
        id: speed
        property string key
        title: "Pointer speed"
        note: "Press the icon for normal"
        Item { width: 260; height: 40; Slide { icon: "mouse-pointer-2"; value: (+Desk.values[speed.key] + 1) / 2; onMoved: to => Desk.set(speed.key, (to * 2 - 1).toFixed(2)); onIconPressed: Desk.set(speed.key, "0") } }
    }
}
