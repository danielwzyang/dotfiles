pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// sound, brightness, battery, bluetooth, night light
Singleton {
    id: root

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource, ...root.playing] }
    readonly property var speaker: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var mic: Pipewire.defaultAudioSource?.audio ?? null
    readonly property real volume: Math.min(1, (speaker?.volume ?? 0) / loudest)
    readonly property real loudest: Prefs.loud ? 1.5 : 1 // 100 is louder then
    readonly property bool muted: speaker?.muted ?? false
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && (!/hdmi|displayport/i.test(n.description + n.name) || n === Pipewire.defaultAudioSink || Quickshell.screens.length > 1))
    // headphones that connect get the sound
    property var earlier: null
    onOutputsChanged: {
        const names = outputs.map(n => n.name), fresh = earlier && outputs.find(n => n.name.startsWith("bluez_output") && !earlier.includes(n.name));
        earlier = names;
        if (fresh) Pipewire.preferredDefaultAudioSink = fresh;
    }
    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    readonly property var playing: Pipewire.nodes.values.filter(n => n.isStream && (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream) // apps with sound
    // the laptop's own are called things like "Raptor Lake-P/U/H cAVS Speaker"
    function soundName(n) {
        const said = n.description || n.name;
        const port = /(?:hdmi|displayport)[^\d]*(\d*)/i.exec(said);
        if (port) return "Screen" + (port[1] && outputs.filter(o => /hdmi|displayport/i.test(o.description)).length > 1 ? " " + port[1] : "");
        if (!/cAVS|sof-|Built-in Audio/i.test(said)) return said;
        return n.isSink ? /headphone/i.test(said) ? "Headphones" : "Laptop speakers" : /stereo|headset/i.test(said) ? "Headset microphone" : "Laptop microphone";
    }
    readonly property string soundIcon: muted ? "volume-x" : volume === 0 ? "volume-0" : volume < .5 ? "volume-1" : "volume-2"

    function setVolume(to) { if (speaker) { speaker.muted = false; speaker.volume = to * loudest; } }
    function toggleMute() { if (speaker) speaker.muted = !speaker.muted; }

    signal level(string icon, real value)
    function soundKey(by) {
        if (!speaker) return;
        if (by) setVolume(Math.max(0, Math.min(1, volume + by * .05)));
        else toggleMute();
        level(soundIcon, muted ? 0 : volume);
    }
    function micKey() {
        if (!mic) return;
        mic.muted = !mic.muted;
        level(mic.muted ? "mic-off" : "mic", mic.muted ? 0 : Math.min(1, mic.volume));
    }
    function lightKey(by) {
        if (!brightness) return;
        setBrightness(Math.min(1, brightness + by * .05));
        level("sun", brightness);
    }

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery?.isPresent ?? false
    readonly property real charge: battery?.percentage ?? 0
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging || battery?.state === UPowerDeviceState.FullyCharged || battery?.state === UPowerDeviceState.PendingCharge
    readonly property string batteryIcon: !hasBattery ? "battery-charge-10" : (charging ? "battery-charge-" : "battery-") + Math.round(charge * 10)
    readonly property int batteryLevel: !hasBattery || charging ? 0 : charge <= .15 ? 2 : charge <= .3 ? 1 : 0 // yellow, then red
    readonly property string batteryText: {
        if (!hasBattery) return "Plugged in";
        const left = charging ? battery.timeToFull : battery.timeToEmpty;
        const time = left <= 0 ? "" : left < 3600 ? Math.round(left / 60) + " min" : Math.round(left / 3600) + " h";
        return Math.round(charge * 100) + "%" + (time ? ", " + time + (charging ? " to full" : " left") : charging ? ", plugged in" : "");
    }

    // the laptop can stop at 80%, which keeps the battery good for longer
    property bool canCare: false
    property bool care: false
    function setCare(to) {
        care = to;
        careRun.command = ["sh", "-c", careFind + 'busctl call org.freedesktop.UPower "$d" org.freedesktop.UPower.Device EnableChargeThreshold b ' + to];
        careRun.running = true;
    }
    readonly property string careFind: 'd=$(upower -e | grep -m1 /battery_); [ "$d" ] || exit; '
    Process { id: careRun; onExited: careGet.running = true }
    Process {
        id: careGet
        running: true
        command: ["sh", "-c", root.careFind + 'for p in Supported Enabled; do busctl get-property org.freedesktop.UPower "$d" org.freedesktop.UPower.Device ChargeThreshold$p; done']
        stdout: StdioCollector { onStreamFinished: { const [can, on] = text.split("\n"); root.canCare = can === "b true"; root.care = on === "b true"; } }
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool bluetooth: adapter?.enabled ?? false
    function toggleBluetooth() { if (adapter) adapter.enabled = !adapter.enabled; }
    property string joining: "" // the address of the device that is being connected, and of the last one that didn't work
    property string refused: ""
    function join(device) {
        if (blue.running) return;
        refused = "";
        joining = device.address;
        blue.command = ["bash", Quickshell.shellPath("svc/blue.sh"), device.dbusPath];
        blue.running = true;
    }
    Process { id: blue; onExited: code => { if (code) root.refused = root.joining; root.joining = ""; } }

    property real brightness: 0
    function readBrightness() { getLight.running = true; }
    function setBrightness(to) {
        brightness = Math.max(.01, to); // never fully black
        lightSoon.restart();
    }
    Timer { id: lightSoon; interval: 30; onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(root.brightness * 100) + "%"]) }
    Process {
        id: getLight
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector { onStreamFinished: { const at = /,(\d+)%,/.exec(text); if (at) root.brightness = at[1] / 100; } }
    }

    // noctalia still does the warm screen, this only says if it is on
    property alias nightLight: kept.nightLight
    function toggleNightLight() {
        nightLight = !nightLight;
        noctalia([nightLight ? "nightlight-enable" : "nightlight-disable"]);
    }
    FileView {
        path: Quickshell.statePath("kept.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property bool nightLight: true }
    }

    property bool awake: false // no lock, no sleep and the screen stays on, until it's turned off or the shell restarts. the bar in ../shell.qml asks for it

    function noctalia(args) { Quickshell.execDetached(["noctalia", "msg", ...args]); }
    signal lockAsked() // see ../Lock.qml
    Timer { id: sleepSoon; interval: 500; onTriggered: Quickshell.execDetached(["systemctl", "suspend"]) }
    function power(what) {
        if (what === "lock") lockAsked();
        else if (what === "suspend") { lockAsked(); sleepSoon.restart(); }
        else if (what === "logout") Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
        else Quickshell.execDetached(["systemctl", what]);
    }
}
