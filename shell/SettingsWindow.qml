import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "ui"
import "svc"

FloatingWindow {
    id: root

    property string page
    signal picked(string page)
    readonly property var pages: [
        ["wifi", "wifi", "Wifi"], ["bluetooth", "bluetooth", "Bluetooth"], ["sound", "volume-2", "Sound"],
        ["display", "sun", "Display"], ["battery", "battery-medium", "Battery"], ["keys", "keyboard", "Shortcuts"]]

    title: "Settings"
    color: Theme.bg
    implicitWidth: 860
    implicitHeight: 620
    minimumSize: Qt.size(680, 480)

    Column {
        id: side
        x: 12; y: 12
        width: 196
        spacing: 2
        Label { text: "Settings"; height: 40; leftPadding: 10; font { pixelSize: 17; weight: Font.DemiBold } }
        Repeater {
            model: root.pages
            Row36 {
                required property var modelData
                icon: modelData[1]
                title: modelData[2]
                open: root.page === modelData[0]
                on: open
                onPressed: root.picked(modelData[0])
            }
        }
    }
    Rectangle { x: 220; width: 1; height: parent.height; color: Theme.line }

    Flickable {
        anchors { fill: parent; leftMargin: 221 }
        contentHeight: page.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: page
            y: 24
            width: Math.min(620, parent.width - 48)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20
            Label { text: root.pages.find(p => p[0] === root.page)[2]; font { pixelSize: 20; weight: Font.DemiBold } }
            Loader { width: parent.width; sourceComponent: ({ wifi, bluetooth, sound, display, battery, keys })[root.page] }
        }
    }

    Component {
        id: wifi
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
    }

    Component {
        id: bluetooth
        Column {
            id: blue
            spacing: 20
            readonly property var devices: (Sys.adapter?.devices.values ?? []).filter(d => d.name && d.name !== d.address.replace(/:/g, "-"))
            Group {
                Option { title: "Bluetooth"; note: Sys.adapter ? "" : "No bluetooth found"; Toggle { on: Sys.bluetooth; onPressed: Sys.toggleBluetooth() } }
                Option {
                    visible: Sys.bluetooth
                    title: "Look for new devices"
                    Toggle { on: Sys.adapter?.discovering ?? false; onPressed: Sys.adapter.discovering = !Sys.adapter.discovering }
                }
            }
            Group {
                visible: Sys.bluetooth && blue.devices.length > 0
                title: "Devices"
                Repeater {
                    model: blue.devices
                    Row36 {
                        required property var modelData
                        icon: "bluetooth"
                        title: modelData.name
                        on: modelData.connected
                        note: modelData.connected ? "Connected" + (modelData.batteryAvailable ? ", " + Math.round(modelData.battery * 100) + "%" : "") : modelData.pairing ? "Pairing" : modelData.paired ? "Paired" : ""
                        onPressed: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
                    }
                }
            }
        }
    }

    Component {
        id: sound
        Column {
            spacing: 20
            Group {
                title: "Output"
                Slide { icon: Sys.soundIcon; value: Sys.muted ? 0 : Sys.volume; onMoved: to => Sys.setVolume(to); onIconPressed: Sys.toggleMute() }
                Repeater {
                    model: Sys.outputs
                    Row36 {
                        required property var modelData
                        on: modelData === Pipewire.defaultAudioSink
                        icon: on ? "check" : ""
                        title: modelData.description || modelData.name
                        onPressed: Pipewire.preferredDefaultAudioSink = modelData
                    }
                }
            }
            Group {
                title: "Microphone"
                Slide {
                    icon: Sys.mic?.muted ? "mic-off" : "mic"
                    value: Sys.mic?.muted ? 0 : Math.min(1, Sys.mic?.volume ?? 0)
                    onMoved: to => { if (Sys.mic) { Sys.mic.muted = false; Sys.mic.volume = to; } }
                    onIconPressed: if (Sys.mic) Sys.mic.muted = !Sys.mic.muted
                }
                Repeater {
                    model: Sys.inputs
                    Row36 {
                        required property var modelData
                        on: modelData === Pipewire.defaultAudioSource
                        icon: on ? "check" : ""
                        title: modelData.description || modelData.name
                        onPressed: Pipewire.preferredDefaultAudioSource = modelData
                    }
                }
            }
        }
    }

    Component {
        id: display
        Group {
            Slide { icon: "sun"; value: Sys.brightness; onMoved: to => Sys.setBrightness(to) }
            Option { title: "Night light"; note: "Warmer screen from 8 PM to 7 AM"; Toggle { on: Sys.nightLight; onPressed: Sys.toggleNightLight() } }
        }
    }

    Component {
        id: battery
        Group {
            Option { title: Sys.batteryText; note: Sys.hasBattery && Sys.battery.healthSupported ? "Holds " + Math.round(Sys.battery.healthPercentage) + "% of what it did new" : ""; Ic { name: Sys.batteryIcon; size: 20 } }
            Option {
                title: "Mode"
                Choice {
                    options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Fast"]]
                    value: PowerProfiles.profile
                    onPicked: to => PowerProfiles.profile = to
                }
            }
            Option { title: "Lock the screen"; note: "After 10 minutes, and when you close the lid"; Button { text: "Lock now"; onPressed: Sys.power("lock") } }
        }
    }

    Component {
        id: keys
        Group {
            Repeater {
                model: [["Search", "Super"], ["Switch windows", "Alt + Tab"], ["Close", "Alt + F4 or Super + Q"],
                    ["Side by side", "Super + Left or Right"], ["Fill the screen", "Super + Up"], ["Clipboard", "Super + V"],
                    ["Screenshot", "Print"], ["Whole screen", "Shift + Print"], ["Lock", "Super + L"], ["Settings", "Super + ,"]]
                Option {
                    required property var modelData
                    height: 36
                    title: modelData[0]
                    Label { text: parent.parent.modelData[1]; color: Theme.subtle }
                }
            }
        }
    }
}
