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
    property int warmth: 4000
    Component.onCompleted: Run.script("system", ["warmth"], got => { if (+got) warmth = +got; })
    Group {
        Slide { icon: "sun"; value: Sys.brightness; onMoved: to => Sys.setBrightness(to) }
        Option { title: "Eye comfort"; note: "Warmer colors with less blue light, all day"; Toggle { on: Sys.nightLight; onPressed: Sys.toggleNightLight() } }
        Fold {
            shown: Sys.nightLight
            Option {
                title: "How warm"
                Choice { options: [[5200, "A little"], [4359, "Normal"], [3600, "Warm"], [2900, "Very"]]; value: options.reduce((a, b) => Math.abs(b[0] - root.warmth) < Math.abs(a[0] - root.warmth) ? b : a)[0]; onPicked: to => { root.warmth = to; Run.script("system", ["warmth", String(to)]); } }
            }
        }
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
        Fold {
            shown: Desk.values.mirror === "0"
            Option {
                title: "Where it stands"
                note: "So the mouse goes there the right way"
                Choice { options: [["left", "Left"], ["up", "Above"], ["right", "Right"]]; value: Desk.values.side; onPicked: to => Desk.set("side", to) }
            }
        }
        Option {
            title: "Turn the screen"
            Choice { options: [["0", "No"], ["1", "Left"], ["2", "Around"], ["3", "Right"]]; value: Desk.values.turn; onPicked: to => Desk.set("turn", to) }
        }
    }
    Wallpapers {}
}
