import QtQuick
import "."

Rectangle {
    id: root

    property var windows: []
    property Component preview
    property int current: 1
    property int picked: 1
    property var dragItem: null
    // 0: the windows of one workspace are where they really are, 1: all of them next to each other
    property real open: 1
    property int zoomed: 1 // that workspace
    property string front: "" // the window that was picked there
    function mix(from, to) { return from + (to - from) * open; }
    signal cancel()
    signal go(int n, var entry)
    signal moveTo(var entry, int n)
    signal dismiss(var entry)

    // tiles stay the same items while windows come, go and move, a new one would flash until it has its picture
    property var entries: ({}) // by address
    property var spots: ({})
    property var order: ({}) // which is in front of which
    readonly property real boxWidth: (width - 36) / 2
    readonly property real boxHeight: (height - 36) / 2
    onWindowsChanged: sync()
    onBoxWidthChanged: sync()
    onBoxHeightChanged: sync()
    ListModel { id: tiles }
    function sync() {
        const now = {}, where = {}, depth = {};
        windows.forEach((c, i) => { const key = c.address ?? "#" + i; now[key] = c; depth[key] = i; });
        for (let n = 1; n <= 4; n++) {
            // in an order that stays the same: left to right, minimized ones last
            const keys = Object.keys(now).filter(k => now[k].n === n)
                .sort((a, b) => !!now[a].away - !!now[b].away || (now[a].x ?? 0) - (now[b].x ?? 0) || a.localeCompare(b));
            const x = 24 + (n - 1) % 2 * (boxWidth + 12), y = 58 + Math.floor((n - 1) / 2) * (boxHeight + 12); // under the number
            spread(keys.map(k => now[k]), boxWidth - 24, boxHeight - 58).forEach((s, i) => where[keys[i]] = Qt.rect(x + s.x, y + s.y, s.width, s.height));
        }
        for (let i = tiles.count - 1; i >= 0; i--) if (!now[tiles.get(i).key]) tiles.remove(i);
        entries = now;
        spots = where;
        order = depth;
        dragItem = null;
        const old = [];
        for (let i = 0; i < tiles.count; i++) old.push(tiles.get(i).key);
        for (const key in now) if (!old.includes(key)) tiles.append({ key });
    }
    property string wallpaper
    color: Theme.black
    Paper { anchors.fill: parent; path: root.wallpaper }
    Rectangle { anchors.fill: parent; color: Theme.bg; opacity: root.open * (root.wallpaper ? .85 : 1) }
    focus: true
    Keys.onEscapePressed: cancel()
    Keys.onPressed: e => {
        if (e.key >= Qt.Key_1 && e.key <= Qt.Key_4) go(e.key - Qt.Key_0, null);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) go(picked, null);
        else if (e.key === Qt.Key_Left && picked % 2 === 0) picked--;
        else if (e.key === Qt.Key_Right && picked % 2) picked++;
        else if (e.key === Qt.Key_Up && picked > 2) picked -= 2;
        else if (e.key === Qt.Key_Down && picked <= 2) picked += 2;
        else return;
        e.accepted = true;
    }

    // every window next to each other and as big as fits, whatever covers what on the real screen
    function spread(list, width, height) {
        const gap = 12, n = list.length;
        let best = [], most = -1;
        for (let columns = 1; columns <= n; columns++) {
            const rows = Math.ceil(n / columns);
            const w = (width - gap * (columns - 1)) / columns, h = (height - gap * (rows - 1)) / rows;
            if (w <= 0 || h <= 0) continue;
            let area = 0;
            const places = list.map((c, i) => {
                const real = Qt.size(c.width || root.width, c.height || root.height);
                const scale = Math.min(1, w / real.width, h / real.height);
                const row = Math.floor(i / columns), inRow = row < rows - 1 ? columns : n - columns * (rows - 1);
                const left = (width - inRow * w - (inRow - 1) * gap) / 2;
                const size = Qt.size(real.width * scale, real.height * scale);
                area += size.width * size.height;
                return Qt.rect(left + i % columns * (w + gap) + (w - size.width) / 2, row * (h + gap) + (h - size.height) / 2, size.width, size.height);
            });
            if (area > most) { most = area; best = places; }
        }
        return best;
    }

    component Picture: Rectangle {
        id: picture
        property var entry
        color: Theme.surface
        Loader {
            anchors.fill: parent
            property var entry: picture.entry
            sourceComponent: entry ? root.preview : null
        }
        Image {
            anchors.centerIn: parent
            width: Math.min(28, parent.width, parent.height); height: width
            source: picture.entry && !root.preview ? picture.entry.image ?? "" : ""
        }
    }

    Repeater {
        id: boxes
        model: 4
        Rectangle {
            id: box
            opacity: root.open
            required property int index
            readonly property int n: index + 1
            x: 12 + index % 2 * (width + 12)
            y: 12 + Math.floor(index / 2) * (height + 12)
            width: root.boxWidth; height: root.boxHeight
            radius: Theme.r2
            color: Theme.black
            border { width: 2; color: box.n === root.current ? Theme.accent : over.containsMouse || box.n === root.picked ? Theme.muted : Theme.line }
            Behavior on border.color { ColorAnimation { duration: Theme.fast } }
            Paper { anchors { fill: parent; margins: 2 } path: root.wallpaper; opacity: .6 }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.go(box.n, null) }

            Rectangle {
                x: 10; y: 10; width: 28; height: 28
                radius: Theme.r1
                color: box.n === root.picked ? Theme.accent : Theme.raised
                Label { anchors.centerIn: parent; text: box.n; color: box.n === root.picked ? Theme.bg : Theme.fg }
            }
        }
    }
    Repeater {
        model: tiles
        Picture {
            id: tile
            required property string key
            readonly property rect spot: root.spots[key] ?? Qt.rect(0, 0, 0, 0)
            readonly property bool dragged: root.dragItem === tile
            property point at // while it is dragged, and after a drop until hyprland has moved it
            property bool still: true
            readonly property bool real: !!entry && entry.n === root.zoomed && (!entry.away || key === root.front)
            readonly property bool glides: still && root.open === 1
            entry: root.entries[key] ?? null
            z: dragged ? 3 : key === root.front ? 2 : 1 + (root.order[key] ?? 0) / 1000
            opacity: (real ? 1 : root.open) * (!entry?.away ? 1 : real ? root.mix(1, 0.6) : 0.6)
            x: dragged ? at.x : real ? root.mix(entry.x ?? 0, spot.x) : spot.x
            y: dragged ? at.y : real ? root.mix(entry.y ?? 0, spot.y) : spot.y
            width: real ? root.mix(entry.width || root.width, spot.width) : spot.width
            height: real ? root.mix(entry.height || root.height, spot.height) : spot.height
            Behavior on x { enabled: tile.glides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
            Behavior on y { enabled: tile.glides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
            Behavior on width { enabled: tile.glides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
            Behavior on height { enabled: tile.glides; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
            // around the picture, which would hide the tile's own border
            Rectangle {
                anchors { fill: parent; margins: -3 }
                color: "transparent"
                radius: 4
                border { width: 2; color: Theme.accent }
                opacity: tile.dragged || mouse.containsMouse && root.open === 1 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.fast } }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                hoverEnabled: true
                property point start
                onPressed: e => start = Qt.point(e.x, e.y)
                onPositionChanged: e => {
                    if (!(pressedButtons & Qt.LeftButton)) return;
                    if (!tile.dragged && Math.abs(e.x - start.x) + Math.abs(e.y - start.y) < 5) return;
                    tile.still = false;
                    tile.at = tile.mapToItem(root, e.x - start.x, e.y - start.y);
                    root.dragItem = tile;
                }
                onCanceled: { tile.still = true; root.dragItem = null; }
                onReleased: e => {
                    if (e.button === Qt.MiddleButton) return root.dismiss(tile.entry);
                    tile.still = true;
                    if (!tile.dragged) return root.go(tile.entry.n, tile.entry);
                    for (let i = 0; i < 4; i++) {
                        const b = boxes.itemAt(i);
                        if (b.contains(tile.mapToItem(b, e.x, e.y)) && b.n !== tile.entry.n) return root.moveTo(tile.entry, b.n);
                    }
                    root.dragItem = null;
                }
            }
        }
    }
}
