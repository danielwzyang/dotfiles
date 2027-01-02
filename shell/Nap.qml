import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import "svc"

// what happens by itself: sleep, saver, the power button and apps that open after logging in.
// a video, a recording, music and "stay awake" keep the laptop up
Scope {
    id: root
    property bool trying: false // the test: soon, and without really sleeping
    property bool slept: false
    onTryingChanged: slept = false

    // made again for another time, quickshell loses track of one whose time changes
    readonly property int after: Sys.hasBattery && UPower.onBattery ? Prefs.sleepAfter : Prefs.sleepPlugged
    Variants {
        model: root.after ? [root.after * 60] : []
        IdleMonitor {
            required property var modelData
            enabled: !Sys.awake && !Rec.running && !Media.song?.playing
            timeout: modelData
            onIsIdleChanged: if (isIdle) Sys.power("suspend")
        }
    }
    IdleMonitor {
        enabled: root.trying
        timeout: 1
        respectInhibitors: false
        onIsIdleChanged: if (isIdle) root.slept = true
    }

    readonly property bool low: Prefs.saver && Sys.hasBattery && UPower.onBattery && Sys.charge > 0 && Sys.charge <= .2
    property int before: -1 // the mode it goes back to
    onLowChanged: {
        if (low && PowerProfiles.profile !== PowerProfile.PowerSaver) { before = PowerProfiles.profile; PowerProfiles.profile = PowerProfile.PowerSaver; }
        else if (!low && before >= 0) { if (PowerProfiles.profile === PowerProfile.PowerSaver) PowerProfiles.profile = before; before = -1; }
    }

    // without this the laptop shuts down at once. the press that wakes it up doesn't count
    Process { running: true; command: ["systemd-inhibit", "--what=handle-power-key", "--who=pashell", "--why=settings say what the button does", "--mode=block", "sleep", "infinity"] }
    property real woke: 0
    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser { onRead: line => { if (/PrepareForSleep \(false/.test(line)) root.woke = Date.now(); } }
    }
    GlobalShortcut { name: "power-button"; description: "Power button"; onPressed: button.restart() }
    Timer { id: button; interval: 300; onTriggered: if (Prefs.button && Date.now() - root.woke > 4000) Sys.power(Prefs.button) }

    Process { // once after logging in, not when the shell restarts
        running: true
        command: ["sh", "-c", "set -C; : > \"$XDG_RUNTIME_DIR/rice-started\""]
        onExited: code => { if (!code) later.start(); }
    }
    Timer { id: later; interval: 1500; onTriggered: { for (const id of Prefs.startup) Apps.launch(id); } }
}
