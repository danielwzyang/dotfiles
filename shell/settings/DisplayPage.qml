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
        Slide { icon: "sun"; value: Sys.brightness; onMoved: to => Sys.setBrightness(to) }
        Option { title: "Eye comfort"; note: "Warmer colors with less blue light, all day"; Toggle { on: Sys.nightLight; onPressed: Sys.toggleNightLight() } }
        Option {
            title: "Size"
            note: "How big everything is"
            Choice { options: [["1.666667", "Small"], ["2", "Normal"], ["2.5", "Large"]]; value: Desk.values.scale; onPicked: to => Desk.set("scale", to) }
        }
        Option {
            title: "Refresh rate"
            note: "60 Hz saves battery, 120 Hz moves smoother"
            Choice { options: [["60", "60 Hz"], ["120", "120 Hz"]]; value: Desk.values.hz; onPicked: to => Desk.set("hz", to) }
        }
        Option {
            title: "Second screen"
            note: "For a projector or monitor"
            Choice { options: [["0", "More space"], ["1", "Same picture"]]; value: Desk.values.mirror; onPicked: to => Desk.set("mirror", to) }
        }
    }
    Wallpapers {}
}
