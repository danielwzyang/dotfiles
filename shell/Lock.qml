import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import "ui"
import "svc"

// the lock screen. hyprland keeps everything covered until this says otherwise, even if it crashes:
// then the file below makes the next start lock again, so there is always a place to type
Scope {
    id: root

    readonly property bool locked: session.locked
    property bool checking: false
    property string wrong: ""
    property string typed: ""

    function lock() { if (!session.locked) { wrong = ""; typed = ""; session.locked = true; mark.setText("locked"); } }
    function unlock() { session.locked = false; mark.setText(""); typed = ""; }
    function check() {
        if (checking || !typed) return;
        wrong = "";
        checking = true;
        if (!pam.start()) { checking = false; wrong = "Can't check passwords right now"; }
    }

    GlobalShortcut { name: "lock"; description: "Lock"; onPressed: root.lock() }
    IpcHandler { target: "lock"; function lock(): void { root.lock(); } function locked(): bool { return session.secure; } }
    Connections { target: Sys; function onLockAsked() { root.lock(); } }
    // made again for another time, quickshell loses track of one whose time changes
    Variants { model: Prefs.lockAfter ? [Prefs.lockAfter * 60] : []; IdleMonitor { required property var modelData; timeout: modelData; onIsIdleChanged: if (isIdle) root.lock() } }
    Variants {
        model: Prefs.lockAfter ? [Prefs.lockAfter * 60 + 30] : []
        IdleMonitor { required property var modelData; timeout: modelData; onIsIdleChanged: Sys.noctalia([isIdle ? "dpms-off" : "dpms-on"]) }
    }

    FileView {
        id: mark
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/rice-locked"
        printErrors: false
        blockLoading: true
        Component.onCompleted: if (text().trim() === "locked") root.lock()
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) respond(root.typed)
        onCompleted: result => {
            root.checking = false;
            if (result === PamResult.Success) return root.unlock();
            root.typed = "";
            root.wrong = result === PamResult.MaxTries ? "Too many tries, wait a moment" : "Wrong password";
        }
    }

    WlSessionLock {
        id: session
        WlSessionLockSurface {
            color: "#000000"
            LockCard {
                anchors.fill: parent
                now: clock.date
                checking: root.checking
                wrong: root.wrong
                text: root.typed
                picture: Me.picture
                battery: Sys.hasBattery ? Math.round(Sys.charge * 100) + "%" : ""
                batteryIcon: Sys.batteryIcon
                onTyped: text => { root.typed = text; if (text) root.wrong = ""; }
                onEnter: root.check()
                onPower: what => Sys.power(what)
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
