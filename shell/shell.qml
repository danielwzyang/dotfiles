//@ pragma IconTheme Fluent-dark
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

// the bar and everything that opens from it. hyprland talks to it with
// `qs -c rice ipc call panel toggle search`, see ../hypr/hyprland.lua
ShellRoot {
    id: root

    property string panel: "" // search, wifi, quick, calendar
    property double lastToggle: 0

    function toggle(name) { panel = panel === name ? "" : name; }
    onPanelChanged: {
        if (panel === "wifi") Net.refresh();
        if (panel === "quick") Sys.readBrightness();
    }

    IpcHandler {
        target: "panel"
        function toggle(name: string): void {
            // super can arrive twice for one press
            if (Date.now() - root.lastToggle < 120) return;
            root.lastToggle = Date.now();
            root.toggle(name);
        }
        function settings(): void { root.openSettings(); }
        function open(): string { return root.panel; }
    }

    property string page: "wifi" // the settings page, kept while settings is closed
    IpcHandler {
        target: "settings"
        function page(name: string): void { root.page = name; root.openSettings(); }
        function close(): void { settings.active = false; }
    }

    function openSettings() {
        panel = "";
        const open = ToplevelManager.toplevels.values.find(w => w.title === "Settings" && w.appId === "org.quickshell");
        if (open) open.activate(); else settings.active = true;
    }
    LazyLoader {
        id: settings
        SettingsWindow { page: root.page; onPicked: page => root.page = page; onClosed: settings.active = false }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { left: true; right: true; bottom: true }
            implicitHeight: Theme.bar
            color: Theme.bg
            WlrLayershell.namespace: "rice-bar"

            Bar {
                anchors.fill: parent
                apps: Apps.bar
                open: root.panel
                wifiIcon: Net.icon
                signIn: Net.signIn
                soundIcon: Sys.soundIcon
                batteryIcon: Sys.batteryIcon
                batteryLow: Sys.batteryLow
                now: clock.date
                onToggle: panel => root.toggle(panel)
                onAppPressed: id => { root.panel = ""; Apps.press(id); }
                onAppClosed: id => Apps.closeAll(id)
            }
        }
    }

    // one see-through layer over the screen holds the open panel, a press outside closes it
    PanelWindow {
        visible: !!root.panel
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        WlrLayershell.namespace: "rice-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea { anchors.fill: parent; onPressed: root.panel = "" }

        FocusScope {
            id: place
            anchors { fill: parent; margins: 8 }
            focus: true
            Keys.onEscapePressed: root.panel = ""

            Loader {
                focus: true
                active: !!root.panel
                sourceComponent: ({ search, wifi, quick, calendar })[root.panel] ?? null
                anchors.bottom: parent.bottom
                x: root.panel === "search" ? (place.width - width) / 2 : place.width - width
            }
        }
    }

    Component {
        id: search
        SearchCard {
            id: card
            focus: true
            results: Apps.find(text)
            onLaunch: id => { root.panel = ""; Apps.launch(id); }
            onClose: root.panel = ""
        }
    }
    Component { id: wifi; WifiCard {} }
    Component { id: calendar; CalendarCard { now: clock.date } }
    Component {
        id: quick
        QuickCard {
            volume: Sys.volume
            muted: Sys.muted
            brightness: Sys.brightness
            bluetooth: Sys.bluetooth
            nightLight: Sys.nightLight
            battery: Sys.batteryText
            batteryIcon: Sys.batteryIcon
            onSetVolume: to => Sys.setVolume(to)
            onToggleMute: Sys.toggleMute()
            onSetBrightness: to => Sys.setBrightness(to)
            onToggle: what => what === "bluetooth" ? Sys.toggleBluetooth() : Sys.toggleNightLight()
            onPower: what => { if (what === "settings") return root.openSettings(); root.panel = ""; Sys.power(what); }
        }
    }

    Switcher {}
}
