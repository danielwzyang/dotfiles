import QtQuick
import "."

Rectangle {
    id: root

    property var windows: []
    property Component preview
    property int current: 1
    property int picked: 1
    property var dragItem: null
    signal cancel()
    signal go(int n, var entry)
    signal moveTo(var entry, int n)
    signal dismiss(var entry)

    onWindowsChanged: dragItem = null
    color: Theme.bg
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
        radius: Theme.r1
        clip: true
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
            required property int index
            readonly property int n: index + 1
            // in an order that stays the same: left to right, minimized ones last
            readonly property var entries: root.windows.filter(c => c.n === n).sort((a, b) => !!a.away - !!b.away || (a.x ?? 0) - (b.x ?? 0) || String(a.address).localeCompare(String(b.address)))
            readonly property var places: root.spread(entries, area.width, area.height)
            x: 12 + index % 2 * (width + 12)
            y: 12 + Math.floor(index / 2) * (height + 12)
            width: (root.width - 36) / 2; height: (root.height - 36) / 2
            radius: Theme.r2
            color: Theme.black
            border { width: 2; color: box.n === root.current ? Theme.accent : box.n === root.picked ? Theme.muted : Theme.line }
            MouseArea { anchors.fill: parent; onClicked: root.go(box.n, null) }

            Item {
                id: area
                anchors { fill: parent; margins: 12; topMargin: 46 } // under the number
                Repeater {
                    model: box.entries
                    Picture {
                        id: tile
                        required property var modelData
                        required property int index
                        entry: modelData
                        readonly property rect place: box.places[index] ?? Qt.rect(0, 0, 0, 0)
                        opacity: root.dragItem === tile ? 0 : entry.away ? 0.6 : 1
                        x: place.x; y: place.y
                        width: place.width; height: place.height
                        border { width: mouse.containsMouse ? 1 : 0; color: Theme.accent }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            hoverEnabled: true
                            property point start
                            onPressed: e => start = Qt.point(e.x, e.y)
                            onPositionChanged: e => {
                                if (!(pressedButtons & Qt.LeftButton)) return;
                                if (!root.dragItem && Math.abs(e.x - start.x) + Math.abs(e.y - start.y) < 5) return;
                                const p = tile.mapToItem(root, e.x - start.x, e.y - start.y);
                                ghost.x = p.x;
                                ghost.y = p.y;
                                root.dragItem = tile;
                            }
                            onCanceled: root.dragItem = null
                            onReleased: e => {
                                if (e.button === Qt.MiddleButton) return root.dismiss(tile.entry);
                                if (!root.dragItem) return root.go(box.n, tile.entry);
                                root.dragItem = null;
                                for (let i = 0; i < 4; i++) {
                                    const b = boxes.itemAt(i);
                                    if (b.contains(tile.mapToItem(b, e.x, e.y)) && b !== box) return root.moveTo(tile.entry, b.n);
                                }
                            }
                        }
                    }
                }
            }
            Rectangle {
                x: 10; y: 10; width: 28; height: 28
                radius: Theme.r1
                color: box.n === root.picked ? Theme.accent : Theme.raised
                Label { anchors.centerIn: parent; text: box.n; color: box.n === root.picked ? Theme.bg : Theme.fg }
            }
        }
    }
    Picture {
        id: ghost
        visible: !!root.dragItem
        entry: root.dragItem?.entry ?? null
        width: root.dragItem?.width ?? 0; height: root.dragItem?.height ?? 0
        border { width: 2; color: Theme.accent }
    }
}
