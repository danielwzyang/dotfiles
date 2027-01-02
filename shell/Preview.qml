import QtQuick
import Quickshell
import Quickshell.Wayland
import "ui"
import "svc"

// resting on an app in the bar shows its windows
PanelWindow {
    id: root

    property string app: ""
    property real at: 0 // the middle of its icon
    property bool blocked: false // something else is open
    onBlockedChanged: if (blocked) close()
    readonly property var windows: app ? Apps.windowsOf(app) : []
    onWindowsChanged: if (!windows.length) close()
    visible: !!app && windows.length > 0

    // the next app shows at once while one is open
    property string wanted: ""
    property real wantedAt: 0
    function hover(id, x) {
        wanted = id;
        wantedAt = x;
        leave.stop();
        if (app) show(); else rest.restart();
    }
    function unhover() { wanted = ""; rest.stop(); leave.restart(); }
    function show() {
        if (blocked || !Apps.windowsOf(wanted).length) return close();
        at = wantedAt;
        app = wanted;
    }
    function close() { rest.stop(); leave.stop(); app = ""; }
    Timer { id: rest; interval: 400; onTriggered: root.show() }
    Timer { id: leave; interval: 250; onTriggered: if (!card.hovered) root.close() }

    anchors { left: true; right: true; bottom: true }
    implicitHeight: 200
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    mask: Region { item: card }
    WlrLayershell.namespace: "rice-preview"
    WlrLayershell.layer: WlrLayer.Overlay

    PreviewCard {
        id: card
        x: Math.max(8, Math.min(root.width - width - 8, root.at - width / 2))
        anchors { bottom: parent.bottom; bottomMargin: 8 }
        maximumWidth: root.width - 16
        windows: root.windows.map(w => ({ w, title: w.title }))
        onHoveredChanged: hovered ? leave.stop() : leave.restart()
        onPick: index => { const w = root.windows[index]; root.close(); Apps.show(w); }
        onDismiss: index => root.windows[index].close()
        Behavior on x { enabled: root.visible; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        preview: Component {
            Item {
                id: small
                readonly property var window: parent?.window ?? null
                ScreencopyView { anchors.centerIn: parent; live: root.visible; constraintSize: Qt.size(small.width, small.height); captureSource: small.window?.w ?? null }
            }
        }
    }
}
