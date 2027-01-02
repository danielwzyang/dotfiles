import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "ui"
import "svc"

PanelWindow {
    id: root

    signal close()
    property bool sample: false
    property bool open: false
    property bool started: false
    visible: open || ending.running
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "rice-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: if (!visible) sample = false
    onOpenChanged: open ? begin() : end()

    // the windows glide from where they are to their place in the grid, and back from there
    property int drawn: 0
    function begin() {
        ending.stop();
        rising.stop();
        started = false;
        drawn = 0;
        drawnAll = 0;
        grid.open = 0;
        grid.front = "";
        grid.zoomed = grid.picked = grid.current >= 1 && grid.current <= 4 ? grid.current : 1;
        scene.clients = [];
        if (!sample) scene.refresh();
        late.restart();
    }
    // a window without its picture would flash
    function look() {
        if (open && !started && scene.ready && drawn >= grid.windows.filter(c => c.n === grid.zoomed && !c.away).length) start();
    }
    function start() {
        late.stop();
        if (!open || started) return;
        started = true;
        grid.forceActiveFocus();
        rising.restart();
    }
    function end() {
        late.stop();
        rising.stop();
        if (started) ending.restart();
    }
    // for ../test.py
    function told() {
        const spots = Object.values(grid.spots), over = (a, b) => a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
        return { open: grid.open, pictures: drawnAll, windows: grid.windows.map(w => w.n), over: spots.some((a, i) => spots.slice(i + 1).some(b => over(a, b))) };
    }
    function leave(n) { grid.go(n, null); }
    property int drawnAll: 0
    Timer { id: late; interval: 150; onTriggered: root.start() }
    NumberAnimation { id: rising; target: grid; property: "open"; to: 1; duration: Theme.zoom; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
    SequentialAnimation {
        id: ending
        NumberAnimation { target: grid; property: "open"; to: 0; duration: Theme.zoom; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
        PauseAnimation { duration: 60 } // the real workspace gets there under it
    }
    // not while this still has the keyboard, hyprland would keep it here
    Timer { id: going; interval: 30; property var then; onTriggered: then() }

    Connections { target: scene; function onReadyChanged() { Qt.callLater(root.look); } }
    onDrawnChanged: look()

    Scene { id: scene }
    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() { if (root.open && !root.sample) scene.refresh(); }
    }
    WorkspaceGrid {
        id: grid
        anchors.fill: parent
        enabled: root.open
        opacity: root.started ? 1 : 0
        wallpaper: Prefs.wallpaper
        current: root.sample ? 1 : Hyprland.focusedWorkspace?.id ?? 1
        windows: !root.visible ? [] : root.sample ? [
            { n: 1, x: 0, y: 0, width: grid.width / 2, height: grid.height, image: Apps.image(Apps.pinned[0] ?? "application-x-executable") },
            { n: 1, x: grid.width / 2, y: 0, width: grid.width / 2, height: grid.height, image: Apps.image(Apps.pinned[1] ?? "application-x-executable") },
            { n: 1, away: true, image: Apps.image(Apps.pinned[2] ?? "application-x-executable") }
        ] : scene.windows
        onCancel: root.close()
        onGo: (n, c) => {
            if (!root.started) return;
            zoomed = n;
            front = c?.address ?? "";
            if (!root.sample) { going.then = () => scene.go(n, c); going.restart(); }
            root.close();
        }
        onMoveTo: (c, n) => { if (root.sample) grid.dragItem = null; else scene.send(c, n); }
        onDismiss: c => { if (!root.sample) scene.dismiss(c); }
        preview: Component {
            Item {
                readonly property var entry: parent?.entry ?? null
                Timer { id: early; running: true; interval: 250 } // the icon is only for windows without a picture
                Image {
                    visible: !view.hasContent && !early.running
                    anchors.centerIn: parent
                    width: Math.min(48, parent.width, parent.height); height: width
                    source: parent.entry?.image ?? ""
                }
                ScreencopyView {
                    id: view
                    anchors.centerIn: parent
                    live: true
                    constraintSize: Qt.size(parent.width, parent.height)
                    captureSource: parent.entry?.w ?? null
                    onHasContentChanged: {
                        if (hasContent) root.drawnAll++;
                        if (hasContent && parent.entry?.n === grid.zoomed && !parent.entry.away) root.drawn++;
                    }
                }
            }
        }
    }
}
