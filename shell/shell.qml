//@ pragma IconTheme Windows
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import "ui"
import "svc"

// the bar and everything that opens from it. keys reach it as hyprland global
// shortcuts, see ../hypr/keys.lua, and scripts with `qs -c rice ipc call panel toggle search`
ShellRoot {
    id: root

    property string panel: "" // search, wifi, quick, calendar, app
    property string menuApp: "" // the app whose menu is open, and where its icon is
    property real menuAt: 0

    function toggle(name) { if (lock.locked) return; panel = panel === name ? "" : name; }
    function overview() {
        if (lock.locked) return;
        switcher.windows = [];
        toggle("overview");
    }
    GlobalShortcut { name: "overview"; description: "Overview"; onPressed: root.overview() }
    // going to another window or workspace closes what is open
    Connections { target: Hyprland; function onActiveToplevelChanged() { if (Hyprland.activeToplevel && root.panel !== "overview") root.panel = ""; } function onFocusedWorkspaceChanged() { if (root.panel !== "overview") root.panel = ""; } }
    onPanelChanged: {
        if (panel) beside.close();
        if (panel === "wifi") Net.refresh();
        if (panel === "quick") Sys.readBrightness();
    }

    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.toggle(name); }
        function settings(): void { root.openSettings(); }
        function open(): string { return root.panel; }
    }

    GlobalShortcut { name: "search"; description: "Search"; onPressed: root.toggle("search") }
    GlobalShortcut { name: "display"; description: "Screens"; onPressed: { root.page = "display"; root.openSettings(); } }
    GlobalShortcut { name: "settings"; description: "Settings"; onPressed: root.openSettings() }

    // what search can start: an app, a settings page or an action
    function launch(id) {
        if (id === "do:screenshot" || id === "do:record") return shot.start(false);
        panel = "";
        if (id.startsWith("page:")) openSettings(id);
        else if (id.startsWith("file:")) Files.open(id.slice(5));
        else if (id.startsWith("copy:")) Quickshell.execDetached(["wl-copy", id.slice(5)]);
        else if (id === "do:clipboard" || id === "do:emoji") toggle(id.slice(3));
        else if (id.startsWith("do:")) Sys.power(id.slice(3));
        else Apps.launch(id);
    }

    property string settingsSpot
    property string page: "wifi" // the settings page, kept while settings is closed
    IpcHandler {
        target: "settings"
        function page(name: string): void { root.page = name; root.openSettings(); }
        function close(): void { root.closeSettings(); }
    }

    function closeSettings() { settings.active = false; }
    function openSettings(id) { // "page:touchpad:Touchpad/Tap to click", or nothing for the last page
        panel = "";
        const [, to, ...spot] = (id ?? "").split(":");
        if (to) page = to;
        settingsSpot = "";
        settingsSpot = spot.join(":");
        const open = ToplevelManager.toplevels.values.find(w => w.title === "Settings" && w.appId === "org.quickshell");
        if (open) Apps.show(open); else settings.active = true;
    }
    LazyLoader {
        id: settings
        SettingsWindow {
            id: window
            page: root.page
            spot: root.settingsSpot
            Connections { target: root; function onSettingsSpotChanged() { if (root.settingsSpot) window.spot = root.settingsSpot; } }
            onPicked: page => root.page = page
            onClosed: settings.active = false
        }
    }

    Component.onCompleted: Power.start()
    Binding { target: Theme; property: "clock24"; value: Prefs.clock24 }
    Binding { target: Theme; property: "dates"; value: Prefs.dates }
    Binding { target: Theme; property: "still"; value: Desk.values.still === "1" }
    Wallpaper {}
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Variants {
        id: bars
        model: Quickshell.screens
        PanelWindow {
            id: taskbar
            required property var modelData
            screen: modelData
            anchors { left: true; right: true; bottom: true }
            implicitHeight: Theme.bar
            color: Theme.bg
            WlrLayershell.namespace: "rice-bar"
            WlrLayershell.layer: Apps.overVideo ? WlrLayer.Overlay : WlrLayer.Top

            property alias bar: bar
            IdleInhibitor { window: taskbar; enabled: Sys.awake }
            Bar {
                id: bar
                anchors.fill: parent
                apps: Apps.bar
                open: root.panel
                wifiIcon: Net.icon
                signIn: Net.signIn
                soundIcon: Sys.soundIcon
                batteryIcon: Sys.batteryIcon
                batteryLevel: Sys.batteryLevel
                now: clock.date
                charge: Sys.hasBattery ? Math.round(Sys.charge * 100) + "%" : ""
                usb: Drives.drives.length > 0
                tray: SystemTray.items.values.length > 0
                onSoundTurned: by => Sys.soundKey(by)
                onToggle: panel => root.toggle(panel)
                onElsewhere: root.panel = ""
                onDesktop: { root.panel = ""; Apps.desktop(); }
                workspace: Hyprland.focusedWorkspace?.id ?? 1
                filled: Apps.filled
                onWorkspacePicked: n => { root.panel = ""; Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ workspace = ${n} })`]); }
                onAppPressed: id => { root.panel = ""; previews.close(); Apps.press(id); }
                onAppHovered: (id, x) => previews.hover(id, x)
                onAppLeft: previews.unhover()
                onArranged: ids => Apps.arrange(ids)
                recording: Rec.running ? Rec.time : ""
                onRecordingPressed: Rec.stop()
                note: Note.text
                onNotePressed: Note.open()
                onAppClosed: id => Apps.closeAll(id)
                onAppMenu: (id, x) => { root.panel = ""; root.menuApp = id; root.menuAt = x; root.panel = "app"; }
            }
        }
    }

    // one see-through layer over the screen holds the open panel, a press outside closes it
    PanelWindow {
        visible: !!root.panel && !["overview", "clipboard", "sample", "snap", "emoji"].includes(root.panel)
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        WlrLayershell.namespace: "rice-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea { anchors.fill: parent; onPressed: root.panel = "" }

        // made before it is asked for, so it opens at once
        SearchCard {
            id: search
            visible: root.panel === "search"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
            results: visible ? Files.join(Apps.find(text), text) : []
            onTextChanged: Files.look(text)
            onVisibleChanged: {
                if (!visible) { text = ""; return; }
                start();
                Files.refresh();
                up.restart();
            }
            onLaunch: id => root.launch(id)
            onClose: root.panel = ""
            transform: Translate { id: raise }
            NumberAnimation { id: up; target: raise; property: "y"; from: 12; to: 0; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
        }

        FocusScope {
            id: place
            anchors { fill: parent; margins: 8 }
            focus: true
            Keys.onEscapePressed: root.panel = ""

            Loader {
                id: menu
                focus: true
                active: !!root.panel && root.panel !== "search"
                sourceComponent: ({ wifi, quick, calendar, tray, usb, app: appMenu })[root.panel] ?? null
                anchors.bottom: parent.bottom
                // comes up a little, hyprland fades it in and out
                transform: Translate { id: lift }
                onLoaded: { rise.restart(); place.forceActiveFocus(); }
                NumberAnimation { id: rise; target: lift; property: "y"; from: 12; to: 0; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
                x: root.panel === "app" ? root.menuAt - width / 2 - 8 : place.width - width
            }
        }
    }

    Component {
        id: appMenu
        AppMenu {
            readonly property var open: Apps.windowsOf(root.menuApp)
            name: Apps.entry(root.menuApp)?.name ?? "Settings"
            windows: open.map(w => w.title)
            running: open.length > 0
            canMinimize: open.some(w => !Apps.isAway(w))
            canStay: open.length === 1 && canMinimize
            stays: canStay && !!Apps.tops["0x" + open[0].HyprlandToplevel.address]
            pinned: Apps.isPinned(root.menuApp)
            onPickWindow: index => { const w = open[index]; root.panel = ""; Apps.show(w); }
            onPick: what => {
                const id = root.menuApp;
                root.panel = "";
                if (what === "open") Apps.launch(id);
                if (what === "minimize") Apps.minimize(id);
                if (what === "top") Apps.keepTop(id);
                if (what === "pin") Apps.pin(id);
                if (what === "close") Apps.closeAll(id);
            }
        }
    }
    Component { id: wifi; WifiCard {} }
    Component { id: tray; TrayCard { onClose: root.panel = "" } }
    Component {
        id: usb
        DriveCard {
            drives: Drives.drives
            ejecting: Drives.ejecting
            wrong: Drives.wrong
            why: Drives.why
            onDrivesChanged: if (!drives.length) root.panel = ""
            onOpen: dev => { Drives.open(dev); root.panel = ""; }
            onEject: dev => Drives.eject(dev)
        }
    }
    Component { id: calendar; CalendarCard { now: clock.date } }
    Component { id: vpnList; VpnList {} }
    Binding { target: Vpn; property: "watching"; value: root.panel === "quick" }
    Component {
        id: quick
        QuickCard {
            volume: Sys.volume
            muted: Sys.muted
            soundIcon: Sys.soundIcon
            brightness: Sys.brightness
            bluetooth: Sys.bluetooth
            devices: Component { BlueList {} }
            nightLight: Sys.nightLight
            awake: Sys.awake
            hasVpn: Vpn.all.length > 0
            vpn: Vpn.on
            vpnBusy: !!Vpn.busy
            vpnFailed: !!Vpn.failed
            vpns: Vpn.all.length > 1 ? vpnList : null
            battery: Sys.batteryText
            song: Media.song
            onMedia: what => Media.press(what)
            batteryIcon: Sys.batteryIcon
            batteryLevel: Sys.batteryLevel
            onSetVolume: to => Sys.setVolume(to)
            onToggleMute: Sys.toggleMute()
            outputs: Sys.outputs.map(n => ({ name: Sys.soundName(n), on: n === Pipewire.defaultAudioSink }))
            onPickOutput: index => Pipewire.preferredDefaultAudioSink = Sys.outputs[index]
            onSetBrightness: to => Sys.setBrightness(to)
            onToggle: what => {
                if (what === "bluetooth") Sys.toggleBluetooth();
                if (what === "nightlight") Sys.toggleNightLight();
                if (what === "vpn") Vpn.toggle();
                if (what === "awake") Sys.awake = !Sys.awake;
            }
            onPower: what => { if (what === "battery") root.page = what; if (what === "settings" || what === "battery") return root.openSettings(); root.panel = ""; Sys.power(what); }
        }
    }

    Preview { id: previews; blocked: !!root.panel || lock.locked || shot.picking || switcher.windows.length > 0 }
    GlobalShortcut { name: "emoji"; description: "Emoji"; onPressed: root.toggle("emoji") }
    Emoji { id: emoji; open: root.panel === "emoji"; onClose: root.panel = "" }
    GlobalShortcut { name: "snap"; description: "Window layouts"; onPressed: { snap.byMouse = false; root.toggle("snap"); } }
    GlobalShortcut { name: "snap-hover"; description: "Window layouts from the square button"; onPressed: if (!root.panel && !lock.locked) { snap.byMouse = true; root.panel = "snap"; } }
    GlobalShortcut { name: "snap-away"; description: "The square button was pressed"; onPressed: if (root.panel === "snap") root.panel = "" }
    Snap { id: snap; open: root.panel === "snap"; onClose: if (root.panel === "snap") root.panel = "" }
    Beside { id: beside; onOpened: root.panel = "" }
    Fly { spot: id => bars.instances[0]?.bar.spot(id) ?? width / 2 }
    Overview { id: grid; open: root.panel === "overview"; onClose: root.panel = "" }
    GlobalShortcut { name: "clipboard"; description: "Clipboard"; onPressed: root.toggle("clipboard") }
    Clipboard {
        id: clips
        visible: root.panel === "clipboard" || sample
        sample: root.panel === "sample"
        onCancel: root.panel = ""
    }
    Screenshot { id: shot; locked: lock.locked; onFrozen: { root.panel = ""; switcher.windows = []; } }
    MeterWindow { id: meter }
    BatteryWindow { id: low }
    DriveWindow { blocked: !!root.panel || lock.locked }
    Nap { id: nap }
    Lock { id: lock; onLockedChanged: if (locked) root.panel = "" }
    Switcher { id: switcher; onStarted: root.panel = "" }
    Test { shell: root; card: () => root.panel === "search" ? search : menu.item; shot: shot; overview: grid; switcher: switcher; clipboard: clips; meter: meter; battery: low; previews: previews; emoji: emoji; snap: snap; beside: beside; nap: nap }
}
