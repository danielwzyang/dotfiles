import QtQuick
import Quickshell
import ".."
import "../ui"
import "../svc"

Column {
    id: root
    spacing: 20
    property var spot: ({ on: false, name: "", word: "" })
    property string busy // hidden or hotspot
    property string wrong
    function look() { Run.script("net", ["hotspot"], got => { const [on, name, word] = got.trim().split("\t"); spot = { on: on === "on", name: name ?? "", word: word ?? "" }; }); }
    Component.onCompleted: look()
    Group {
        Option { title: "Wifi"; note: Net.current ? "Connected to " + Net.current.name : "Not connected"; Toggle { on: Net.on; onPressed: Net.toggle() } }
        Option {
            visible: Net.signIn
            title: "This wifi wants you to sign in first"
            Button { text: "Open sign-in page"; strong: true; onPressed: Net.openSignIn() }
        }
        Option { title: "Airplane mode"; note: "Wifi and bluetooth off"; Toggle { on: Net.plane; onPressed: Net.setPlane(!on) } }
    }
    Group { visible: Net.on && Net.networks.length > 0; title: "Networks"; WifiList { all: true } }
    Group {
        visible: Net.on
        title: "Hidden network"
        Column {
            x: 10; topPadding: 6; bottomPadding: 6; spacing: 8
            Field { id: name; width: 280; hint: "Its exact name"; onEdited: root.wrong = ""; onAccepted: word.focusIt() }
            Field { id: word; width: 280; secret: true; hint: "Password"; onEdited: root.wrong = ""; onAccepted: join.pressed() }
            Row {
                spacing: 12
                Button {
                    id: join
                    text: root.busy === "hidden" ? "Connecting" : "Connect"
                    enabled: !!name.text && !root.busy; opacity: enabled ? 1 : 0.4
                    onPressed: {
                        if (!name.text || root.busy) return;
                        root.busy = "hidden"; root.wrong = "";
                        Run.script("net", ["hidden", name.text], (got, code) => { root.busy = ""; if (code) root.wrong = "Couldn't connect, check the name and password"; else name.text = word.text = ""; Net.refresh(); }, word.text + "\n");
                    }
                }
                Label { height: 32; text: root.wrong; color: Theme.warn }
            }
        }
    }
    Group {
        visible: Net.on
        title: "Hotspot"
        Option {
            title: "Share the internet"
            note: root.busy === "hotspot" ? "One moment" : root.spotWrong || "For other devices. Needs a cable or phone for its own, wifi can't do both"
            Toggle { on: root.spot.on; onPressed: { if (root.busy) return; root.busy = "hotspot"; root.spotWrong = ""; Run.script("net", ["share", on ? "off" : "on"], (got, code) => { root.busy = ""; root.spotWrong = code ? "Didn't work, this wifi card may not be able to" : ""; root.look(); Net.refresh(); }); } }
        }
        Option { visible: root.spot.on; height: 36; title: "Name"; Label { text: root.spot.name; color: Theme.muted } }
        Option { visible: root.spot.on; height: 36; title: "Password"; Label { text: root.spot.word; color: Theme.muted } }
    }
    property string spotWrong
}
