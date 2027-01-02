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
        Option { title: "Wifi"; note: Net.current ? "Connected to " + Net.current.name : "Not connected"; Toggle { on: Net.on; onPressed: Net.toggle() } }
        Option {
            visible: Net.signIn
            title: "This wifi wants you to sign in first"
            Button { text: "Open sign-in page"; strong: true; onPressed: Net.openSignIn() }
        }
    }
    Group { visible: Net.on && Net.networks.length > 0; title: "Networks"; WifiList { all: true } }
}
