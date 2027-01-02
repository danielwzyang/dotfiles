import QtQuick
import "."
import "emoji.js" as Emoji

// super+period: every emoji, found by what it means
Card {
    id: root

    property var recent: [] // the ones used last
    signal pick(string emoji)
    signal cancel()

    readonly property int columns: 10
    readonly property var all: Emoji.groups.reduce((a, b) => a.concat(b), [])
    readonly property var latest: recent.map(e => all.find(x => x.emoji === e)).filter(Boolean).slice(0, 20)
    // a group starts on a line of its own
    function full(list) { const more = (columns - list.length % columns) % columns; return list.concat(Array(more).fill(null)); }
    readonly property var groups: (latest.length ? [latest] : []).concat(Emoji.groups).map(full)
    readonly property var results: {
        const words = field.text.trim().toLowerCase().split(/\s+/).filter(Boolean);
        if (!words.length) return groups.reduce((a, b) => a.concat(b), []);
        const fits = (e, w) => (" " + e.words).includes(" " + w);
        const first = e => e.name.toLowerCase().startsWith(words[0]) ? 0 : (" " + e.name.toLowerCase()).includes(" " + words[0]) ? 1 : 2;
        return all.filter(e => words.every(w => fits(e, w))).map((e, i) => ({ e, i, s: first(e) })).sort((a, b) => a.s - b.s || a.i - b.i).map(x => x.e);
    }
    property alias text: field.text
    property alias current: grid.currentIndex
    onResultsChanged: { grid.currentIndex = 0; grid.positionViewAtBeginning(); }
    function use(e) { if (e) pick(e.emoji); }
    function step(by) {
        let at = grid.currentIndex + by;
        while (at > 0 && at < results.length && !results[at]) at += by > 0 ? 1 : -1;
        if (at >= 0 && at < results.length) grid.currentIndex = at;
    }

    implicitWidth: columns * 40 + 16
    Component.onCompleted: field.forceActiveFocus()

    Item {
        width: parent.width; height: 44
        Ic { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; color: Theme.subtle }
        TextInput {
            id: field
            anchors { fill: parent; leftMargin: 44; rightMargin: 12 }
            clip: true
            focus: true
            verticalAlignment: TextInput.AlignVCenter
            font { family: Theme.font; pixelSize: Theme.large }
            color: Theme.fg
            selectionColor: Theme.accentBg
            Keys.onPressed: e => {
                const by = { [Qt.Key_Down]: root.columns, [Qt.Key_Up]: -root.columns, [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[e.key];
                if (by) root.step(by); else return;
                e.accepted = true;
            }
            Keys.onEscapePressed: root.cancel()
            onAccepted: root.use(root.results[grid.currentIndex])
        }
        Label { visible: !field.text; x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Search emoji"; color: Theme.subtle; font.pixelSize: Theme.large }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 8 }
    Item { // so the scrollbar can sit on it
        width: parent.width; height: 7 * 40
        GridView {
            id: grid
            width: parent.width; height: 7 * 40
            cellWidth: 40; cellHeight: 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.results
            highlightMoveDuration: Theme.fast
            highlight: Rectangle { radius: Theme.r1; color: Theme.press }
            delegate: Press {
                required property var modelData
                required property int index
                width: 40; height: 40
                enabled: !!modelData
                onPressed: root.use(modelData)
                onHoveredChanged: if (hovered) grid.hovered = index; else if (grid.hovered === index) grid.hovered = -1
                Text { anchors.centerIn: parent; text: parent.modelData?.emoji ?? ""; font { family: "Noto Color Emoji"; pixelSize: 22 } }
            }
            property int hovered: -1
            Label { visible: !grid.count; anchors.centerIn: parent; text: "Nothing found"; color: Theme.subtle }
        }
        Scroll { of: grid }
    }
    Item { width: 1; height: 8 }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Item { width: 1; height: 6 }
    Item {
        width: parent.width; height: 32
        // where a group starts, the name of the one under the mouse while there is one
        Row {
            visible: !field.text
            Repeater {
                model: root.groups
                Press {
                    required property var modelData
                    required property int index
                    width: 40; height: 32
                    onPressed: {
                        let at = 0;
                        for (let i = 0; i < index; i++) at += root.groups[i].length;
                        grid.currentIndex = at;
                        grid.positionViewAtIndex(at, GridView.Beginning);
                    }
                    Text { visible: !recents.visible; anchors.centerIn: parent; text: parent.modelData[0].emoji; opacity: parent.hovered ? 1 : 0.7; font { family: "Noto Color Emoji"; pixelSize: 16 } }
                    Ic { id: recents; visible: root.latest.length > 0 && parent.index === 0; anchors.centerIn: parent; name: "rotate-ccw" }
                }
            }
        }
        Label { visible: !!field.text; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; text: root.results[grid.hovered >= 0 ? grid.hovered : grid.currentIndex]?.name ?? ""; color: Theme.muted }
    }
}
