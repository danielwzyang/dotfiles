import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland
import "svc"

// sleeps by itself, but only on battery. a video, a recording, music and "stay awake" keep it up
Scope {
    id: root
    property bool trying: false // the test: soon, and without really sleeping
    property bool slept: false
    onTryingChanged: slept = false

    // only ever turned on and off: quickshell loses track of one whose time changes
    IdleMonitor {
        enabled: Sys.hasBattery && UPower.onBattery && !Sys.awake && !Rec.running && !Media.song?.playing
        timeout: 900
        onIsIdleChanged: if (isIdle) Sys.power("suspend")
    }
    IdleMonitor {
        enabled: root.trying
        timeout: 1
        respectInhibitors: false
        onIsIdleChanged: if (isIdle) root.slept = true
    }
}
