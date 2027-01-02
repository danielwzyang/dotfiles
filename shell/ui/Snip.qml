import QtQuick
import "."

Item {
    id: root

    property string picture
    property var windows: []
    property string mode: "Area"
    signal cancel()
    property rect chosen // stays until it is copied or saved
    readonly property bool ready: frozen.status === Image.Ready && (mode === "Screen" || chosen.width > 0)
    signal take(string what, string crop) // copy, save, text or record
    focus: true
    Keys.onEscapePressed: cancel()
    Keys.onPressed: e => {
        if (e.matches(StandardKey.Copy)) crop("copy");
        else if (e.matches(StandardKey.Save)) crop("save");
        else if (e.key === Qt.Key_T && e.modifiers & Qt.ControlModifier) crop("text");
        else if (e.key === Qt.Key_R && e.modifiers & Qt.ControlModifier) crop("record");
        else return;
        e.accepted = true;
    }
    onModeChanged: chosen = Qt.rect(0, 0, 0, 0)

    Image { id: frozen; anchors.fill: parent; source: root.picture; cache: false }

    function selection(x, y) {
        if (mode === "Screen") return Qt.rect(0, 0, width, height);
        if (chosen.width > 0) return chosen;
        if (mode === "Window") {
            for (let i = windows.length - 1; i >= 0; i--) {
                const w = windows[i];
                if (x >= w.at[0] && x < w.at[0] + w.size[0] && y >= w.at[1] && y < w.at[1] + w.size[1])
                    return Qt.rect(w.at[0], w.at[1], w.size[0], w.size[1]);
            }
        } else if (mouse.pressed) {
            return Qt.rect(Math.min(mouse.start.x, x), Math.min(mouse.start.y, y), Math.abs(x - mouse.start.x), Math.abs(y - mouse.start.y));
        }
        return Qt.rect(0, 0, 0, 0);
    }

    function crop(what) {
        if (!ready) return;
        const r = selection(0, 0);
        // the recorder wants it in points, in whole ones
        if (what === "record") return take(what, mode === "Screen" ? "screen" : `${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}`);
        const sx = frozen.sourceSize.width / width, sy = frozen.sourceSize.height / height;
        const x = Math.round(Math.max(0, r.x) * sx), y = Math.round(Math.max(0, r.y) * sy);
        const w = Math.round(Math.min(width, r.x + r.width) * sx) - x;
        const h = Math.round(Math.min(height, r.y + r.height) * sy) - y;
        if (w > 0 && h > 0) take(what, mode === "Screen" ? "screen" : `${w}x${h}+${x}+${y}`);
    }

    readonly property rect box: selection(mouse.mouseX, mouse.mouseY)
    Rectangle { width: root.width; height: root.box.y; color: Theme.scrim }
    Rectangle { y: root.box.y; width: root.box.x; height: root.box.height; color: Theme.scrim }
    Rectangle { x: root.box.right; y: root.box.y; width: root.width - x; height: root.box.height; color: Theme.scrim }
    Rectangle { y: root.box.bottom; width: root.width; height: root.height - y; color: Theme.scrim }
    Rectangle {
        visible: root.box.width > 0 && root.box.height > 0
        x: root.box.x; y: root.box.y; width: root.box.width; height: root.box.height
        color: "transparent"
        border { width: 1; color: Theme.accent }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        property point start
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        onPressed: e => { start = Qt.point(e.x, e.y); root.chosen = Qt.rect(0, 0, 0, 0); }
        onReleased: e => {
            if (root.mode === "Window") root.chosen = root.selection(e.x, e.y);
            if (root.mode !== "Area") return;
            const r = Qt.rect(Math.min(start.x, e.x), Math.min(start.y, e.y), Math.abs(e.x - start.x), Math.abs(e.y - start.y));
            if (r.width > 2 && r.height > 2) root.chosen = r;
        }
    }

    Card {
        id: pill
        x: (root.width - width) / 2; y: 16
        implicitWidth: tools.implicitWidth + 16
        Row {
            id: tools
            spacing: 4
            Item {
                width: 32; height: 32
                Ic { anchors.centerIn: parent; name: "app-window" }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeAllCursor
                    drag { target: pill; minimumX: 0; minimumY: 0; maximumX: root.width - pill.width; maximumY: root.height - pill.height }
                }
            }
            Repeater {
                model: ["Area", "Window", "Screen"]
                Press {
                    required property string modelData
                    width: name.implicitWidth + 24; height: 32
                    open: root.mode === modelData
                    Label { id: name; anchors.centerIn: parent; text: parent.modelData; color: parent.open ? Theme.accent : Theme.fg }
                    onPressed: root.mode = modelData
                }
            }
            Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.lineStrong }
            Repeater {
                model: ["Copy", "Save", "Text", "Record"]
                Press {
                    required property string modelData
                    width: act.implicitWidth + 24; height: 32
                    enabled: root.ready
                    opacity: root.ready ? 1 : 0.4
                    Label { id: act; anchors.centerIn: parent; text: parent.modelData }
                    onPressed: root.crop(modelData.toLowerCase())
                }
            }
            Press { width: 32; height: 32; onPressed: root.cancel(); Ic { anchors.centerIn: parent; name: "x" } }
        }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onPressed: root.cancel() }
}
