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
        ["display", "sun", "Display"], ["battery", "battery-5", "Battery"], ["touchpad", "mouse-pointer-2", "Mouse and touchpad"], ["keys", "keyboard", "Keyboard"]]

    title: "Settings"
    color: Theme.bg
    implicitWidth: 860
    implicitHeight: 660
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
    // printers, users, time zone and the rest
    Row36 { x: 12; width: 196; anchors { bottom: parent.bottom; bottomMargin: 12 } icon: "settings"; title: "More settings"; onPressed: Sys.more("") }
    Rectangle { x: 220; width: 1; height: parent.height; color: Theme.line }

    // the same top as every other window
    MouseArea {
        width: parent.width; height: top.height
        onPositionChanged: root.startSystemMove()
        onDoubleClicked: root.maximized = !root.maximized
    }
    Row {
        id: top
        anchors { right: parent.right; rightMargin: 6 }
        height: 44
        spacing: 2
        Repeater {
            model: ["subtract", root.maximized ? "squares" : "square", "x"]
            Press {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                width: 38; height: 32
                Ic { anchors.centerIn: parent; name: modelData; size: 16 }
                onPressed: modelData === "x" ? root.closed() : modelData === "subtract" ? root.minimized = true : root.maximized = !root.maximized
            }
        }
    }

    Flickable {
        anchors { fill: parent; leftMargin: 221; topMargin: top.height }
        contentHeight: page.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: page
            width: Math.min(620, parent.width - 48)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20
            Label { text: root.pages.find(p => p[0] === root.page)[2]; font { pixelSize: 20; weight: Font.DemiBold } }
            Loader {
                id: body
                width: parent.width
                sourceComponent: ({ wifi, bluetooth, sound, display, battery, touchpad, keys })[root.page]
                onLoaded: appear.restart()
                NumberAnimation { id: appear; target: body; property: "opacity"; from: 0; to: 1; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
            }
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
                        spare: paired ? 24 : 0
                        readonly property bool paired: modelData.paired
                        Press {
                            visible: parent.paired
                            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                            width: 28; height: 28
                            onPressed: parent.modelData.forget()
                            Ic { anchors.centerIn: parent; name: "x"; size: 14; color: Theme.subtle }
                        }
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
                visible: Sys.playing.length > 0
                title: "Apps"
                Repeater {
                    model: Sys.playing
                    Column {
                        id: app
                        required property var modelData
                        width: parent.width
                        Label { leftPadding: 10; height: 28; text: app.modelData.properties["application.name"] || app.modelData.description || app.modelData.name; color: Theme.muted }
                        Slide {
                            readonly property var audio: app.modelData.audio
                            icon: audio?.muted ? "volume-x" : "volume-2"
                            value: audio?.muted ? 0 : Math.min(1, audio?.volume ?? 0)
                            onMoved: to => { audio.muted = false; audio.volume = to; }
                            onIconPressed: audio.muted = !audio.muted
                        }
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
    }

    Component {
        id: touchpad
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
        }
    }
    component Flip: Toggle { property string key; on: Desk.values[key] === "1"; onPressed: Desk.set(key, on ? "0" : "1") }
    component Speed: Option {
        id: speed
        property string key
        title: "Pointer speed"
        note: "Press the icon for normal"
        Item { width: 260; height: 40; Slide { icon: "mouse-pointer-2"; value: (+Desk.values[speed.key] + 1) / 2; onMoved: to => Desk.set(speed.key, (to * 2 - 1).toFixed(2)); onIconPressed: Desk.set(speed.key, "0") } }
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
            Option { visible: Sys.canCare; title: "Stop charging at 80%"; note: "Keeps the battery good for longer"; Toggle { on: Sys.care; onPressed: Sys.setCare(!Sys.care) } }
            Option { title: "Lock the screen"; note: "After 10 minutes, and when you close the lid"; Button { text: "Lock now"; onPressed: Sys.power("lock") } }
        }
    }

    Component {
        id: keys
        Column {
            spacing: 20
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
                title: "Shortcuts"
                Repeater {
                    model: [["Search", "Super"], ["Switch windows", "Alt + Tab"], ["Overview", "Super + Tab"], ["Close", "Alt + F4 or Super + Q"],
                        ["Side by side", "Super + Left or Right"], ["Fill the screen", "Super + Up"], ["Make it small, then minimize", "Super + Down"], ["Show the desktop", "Super + D"],
                        ["Workspace 1 to 4", "Super + 1 to 4"], ["Move a window there", "Super + Shift + 1 to 4"], ["Clipboard history", "Super + V"],
                        ["Area, window or screen", "Print or Super + Shift + S"], ["Copy or save it", "Ctrl + C or Ctrl + S"], ["Whole screen", "Shift + Print"], ["Files", "Super + E"], ["Lock", "Super + L"], ["Settings", "Super + I"], ["Screens", "Super + P"], ["Task manager", "Ctrl + Shift + Esc"]]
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
}
