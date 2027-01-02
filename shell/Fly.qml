import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "ui"
import "svc"

// a minimized window goes into its icon and comes back out of it: a picture of it does, ../hypr/windows.lua moves the real one
PanelWindow {
    id: root
    property var spot: id => width / 2 // where the icon of an app is

    visible: flights.count > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "rice-fly"
    WlrLayershell.layer: WlrLayer.Overlay

    function tell(key, yes) { Quickshell.execDetached(["hyprctl", "eval", `window_ready("${key}", ${yes})`]); }
    function start(parts) {
        const [, how, key, x, y, wide, high, round] = parts;
        const w = ToplevelManager.toplevels.values.find(w => "0x" + w.HyprlandToplevel.address === key);
        if (!w || Theme.pace === 0) return tell(key, false);
        for (let i = flights.count - 1; i >= 0; i--) if (flights.get(i).key === key) flights.remove(i);
        flights.append({ key, grow: how === "grow", app: Apps.idOf(w), x0: +x - (screen?.x ?? 0), y0: +y - (screen?.y ?? 0), wide: +wide, high: +high, round: +round });
    }
    function drop(key) { for (let i = flights.count - 1; i >= 0; i--) if (flights.get(i).key === key) flights.remove(i); }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("rice-fly,")) return;
            root.start(event.data.split(","));
        }
    }
    ListModel { id: flights }

    Repeater {
        model: flights
        Item {
            id: flight
            required property string key
            required property bool grow
            required property string app
            required property real x0
            required property real y0
            required property real wide
            required property real high
            required property real round
            property bool seen: false
            property real far: grow ? 1 : 0 // 1 is inside the icon
            readonly property real to: 40 / Math.max(wide, high)
            readonly property real size: 1 + (to - 1) * far
            readonly property point icon: Qt.point(root.spot(app), root.height - Theme.bar / 2)

            width: wide; height: high
            x: x0 + (icon.x - wide / 2 - x0) * far
            y: y0 + (icon.y - high / 2 - y0) * far
            scale: size
            opacity: seen ? Math.min(1, (1 - far) * 2.5) : 0

            ClippingRectangle {
                anchors.fill: parent
                radius: flight.round
                color: "transparent"
                ScreencopyView {
                    id: view
                    anchors.fill: parent
                    captureSource: ToplevelManager.toplevels.values.find(w => "0x" + w.HyprlandToplevel.address === flight.key) ?? null
                    onHasContentChanged: if (hasContent && !flight.seen) flight.begin()
                }
            }
            Rectangle { // an edge, or a dark window gets lost on a dark one
                anchors.fill: parent
                radius: flight.round
                color: "transparent"
                border { width: 1 / flight.size; color: Theme.lineStrong }
                opacity: Math.min(1, flight.far * 8)
            }
            Component.onCompleted: if (view.hasContent) begin()
            Timer { id: late; running: true; interval: 140; onTriggered: if (!flight.seen) { root.tell(flight.key, false); root.drop(flight.key); } }
            function begin() {
                if (seen) return;
                seen = true;
                if (grow) { root.tell(key, true); move.start(); } else shown.start();
            }
            Timer { id: shown; interval: 20; onTriggered: { root.tell(flight.key, true); move.start(); } } // the picture is over the window now
            NumberAnimation {
                id: move
                target: flight; property: "far"
                to: flight.grow ? 0 : 1
                duration: Theme.zoom
                easing { type: Easing.BezierSpline; bezierCurve: Theme.ease }
                onFinished: if (flight.grow) { root.tell(flight.key, true); gone.start(); } else root.drop(flight.key)
            }
            Timer { id: gone; interval: 60; onTriggered: root.drop(flight.key) } // the window is under it by now
        }
    }
}
