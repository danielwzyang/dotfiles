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
        Option { title: "Middle click pastes"; note: "What you selected last, like most linux apps do"; Flip { key: "paste" } }
    }
    Group {
        title: "Touchpad"
        Option { title: "Touchpad"; note: "Off, only a mouse works"; Flip { key: "ttouch" } }
        Speed { key: "speed" }
        Option { title: "Natural scrolling"; note: "The page follows your fingers"; Flip { key: "natural" } }
        Option { title: "Tap to click"; note: "Two fingers is a right click"; Flip { key: "tap" } }
        Option {
            title: "Scroll speed"
            Choice { options: [["0.5", "Slow"], ["1", "Normal"], ["2", "Fast"]]; value: Desk.values.tscroll; onPicked: to => Desk.set("tscroll", to) }
        }
        Option {
            title: "Right click"
            note: "When you press it down"
            Choice { options: [["0", "Two fingers"], ["1", "Right corner"]]; value: Desk.values.corner; onPicked: to => Desk.set("corner", to) }
        }
        Option { title: "Off while you type"; note: "So your palm doesn't move the mouse"; Flip { key: "typing" } }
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
