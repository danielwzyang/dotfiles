import QtQuick
import QtQuick.Shapes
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

    // drawing on it. every mark is a svg path, so ../svc/shot.sh can draw the same ones on the picture itself
    property string tool: "" // pen, highlight, arrow, square or blur
    property color ink: Theme.live
    property var marks: [] // [{tool, path, ink, box}]
    property var now: null // the one being drawn
    property var trail: []
    function wide(tool) { return tool === "highlight" ? 16 : 3; }
    function pick(what) { tool = tool === what ? "" : what; if (what === "highlight" && tool) ink = Theme.warn; }
    function undo() { marks = marks.slice(0, -1); }
    function mark(points) {
        const n = v => +v.toFixed(1), a = points[0], b = points[points.length - 1];
        const at = Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(a.x - b.x), Math.abs(a.y - b.y));
        let path = "";
        if (tool === "pen") { // through the middles, so it is round
            path = `M ${n(a.x)} ${n(a.y)}`;
            for (let i = 1; i < points.length - 1; i++) path += ` Q ${n(points[i].x)} ${n(points[i].y)} ${n((points[i].x + points[i + 1].x) / 2)} ${n((points[i].y + points[i + 1].y) / 2)}`;
            path += ` L ${n(b.x)} ${n(b.y)}`;
        } else if (tool === "highlight") path = `M ${n(a.x)} ${n(a.y)} L ${n(b.x)} ${n(Math.abs(b.y - a.y) < 12 ? a.y : b.y)}`; // along a line of text
        else if (tool === "square") path = `M ${n(at.x)} ${n(at.y)} L ${n(at.right)} ${n(at.y)} L ${n(at.right)} ${n(at.bottom)} L ${n(at.x)} ${n(at.bottom)} Z`;
        else if (tool === "arrow") {
            const length = Math.hypot(b.x - a.x, b.y - a.y), head = Math.min(16, length / 2), way = Math.atan2(b.y - a.y, b.x - a.x);
            const side = by => `${n(b.x - head * Math.cos(way + by))} ${n(b.y - head * Math.sin(way + by))}`;
            path = `M ${n(a.x)} ${n(a.y)} L ${n(b.x)} ${n(b.y)} M ${side(.55)} L ${n(b.x)} ${n(b.y)} L ${side(-.55)}`;
        }
        return { tool, path, ink: String(ink), box: at };
    }
    // what shot.sh needs, in pixels from the corner of the picture: blurred parts | what magick draws
    function drawing(left, top, scale) {
        const blurs = marks.filter(m => m.tool === "blur").map(m => {
            const x = Math.max(0, Math.round(m.box.x * scale - left)), y = Math.max(0, Math.round(m.box.y * scale - top));
            return `${Math.round(m.box.right * scale - left) - x}x${Math.round(m.box.bottom * scale - top) - y}+${x}+${y}`;
        }).filter(b => /^[1-9]\d*x[1-9]/.test(b));
        const lines = marks.filter(m => m.path).map(m => `stroke '${m.ink}' stroke-opacity ${m.tool === "highlight" ? .35 : 1} stroke-width ${wide(m.tool)} path '${m.path}'`);
        return !marks.length ? "" : blurs.join(",") + "|" + (lines.length ? `translate ${-left},${-top} scale ${scale},${scale} fill none stroke-linecap round stroke-linejoin round ` + lines.join(" ") : "");
    }
    focus: true
    Keys.onEscapePressed: cancel()
    Keys.onPressed: e => {
        if (e.matches(StandardKey.Copy)) crop("copy");
        else if (e.matches(StandardKey.Save)) crop("save");
        else if (e.matches(StandardKey.Undo)) undo();
        else if (e.key === Qt.Key_T && e.modifiers & Qt.ControlModifier) crop("text");
        else if (e.key === Qt.Key_R && e.modifiers & Qt.ControlModifier) crop("record");
        else return;
        e.accepted = true;
    }
    onModeChanged: chosen = Qt.rect(0, 0, 0, 0)
    onReadyChanged: if (!ready) { tool = ""; marks = []; }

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
        if (w > 0 && h > 0) take(what, (mode === "Screen" ? "screen" : `${w}x${h}+${x}+${y}`) + (what === "text" ? "" : " " + drawing(x, y, sx)));
    }

    readonly property rect box: selection(mouse.mouseX, mouse.mouseY)
    Component {
        id: drawn
        Item {
            id: one
            property var it: parent?.it ?? null
            Shape {
                visible: !!one.it?.path
                preferredRendererType: Shape.CurveRenderer
                opacity: one.it?.tool === "highlight" ? .35 : 1
                ShapePath {
                    strokeColor: one.it?.ink ?? "transparent"; strokeWidth: root.wide(one.it?.tool)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathSvg { path: one.it?.path ?? "" }
                }
            }
            ShaderEffectSource {
                visible: one.it?.tool === "blur"
                readonly property rect at: one.it?.box ?? Qt.rect(0, 0, 0, 0)
                x: at.x; y: at.y; width: at.width; height: at.height
                sourceItem: visible ? frozen : null
                sourceRect: at
                textureSize: Qt.size(Math.max(1, Math.round(width / 10)), Math.max(1, Math.round(height / 10)))
                smooth: false
            }
        }
    }
    Item { // nothing outside of the picture
        x: root.box.x; y: root.box.y; width: root.box.width; height: root.box.height
        clip: true
        Item {
            x: -root.box.x; y: -root.box.y
            Repeater { model: root.marks; Loader { required property var modelData; property var it: modelData; sourceComponent: drawn } }
            Loader { property var it: root.now; active: !!it; sourceComponent: drawn }
        }
    }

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
        onPressed: e => {
            start = Qt.point(e.x, e.y);
            if (root.tool) { root.trail = [start, start]; root.now = null; }
            else root.chosen = Qt.rect(0, 0, 0, 0);
        }
        onPositionChanged: e => {
            if (!pressed || !root.tool) return;
            const last = root.trail[root.trail.length - 1];
            if (Math.hypot(e.x - last.x, e.y - last.y) < 2) return;
            if (root.tool === "pen") root.trail.push(Qt.point(e.x, e.y)); else root.trail = [start, Qt.point(e.x, e.y)];
            root.now = root.mark(root.trail);
        }
        onReleased: e => {
            if (root.tool) {
                if (root.now) root.marks = [...root.marks, root.now];
                root.now = null;
                return;
            }
            if (root.mode === "Window") root.chosen = root.selection(e.x, e.y);
            if (root.mode !== "Area") return;
            const r = Qt.rect(Math.min(start.x, e.x), Math.min(start.y, e.y), Math.abs(e.x - start.x), Math.abs(e.y - start.y));
            if (r.width > 2 && r.height > 2) root.chosen = r;
        }
    }

    Card {
        id: pill
        x: (root.width - width) / 2
        y: root.chosen.width > 0 && root.chosen.y < 72 && root.chosen.bottom < root.height - 72 ? root.height - height - 16 : 16 // next to what you draw on
        implicitWidth: tools.implicitWidth + 16
        Row {
            id: tools
            spacing: 4
            Item {
                width: 32; height: 32
                Ic { anchors.centerIn: parent; name: "grip"; color: Theme.subtle }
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
                model: ["pen", "highlight", "arrow", "square", "blur"]
                Press {
                    required property string modelData
                    width: 32; height: 32
                    enabled: root.ready
                    opacity: root.ready ? 1 : 0.4
                    open: root.tool === modelData
                    onPressed: root.pick(modelData)
                    onHoveredChanged: root.tip(hovered, this, { pen: "Pen", highlight: "Highlighter", arrow: "Arrow", square: "Box", blur: "Blur" }[modelData])
                    Ic { anchors.centerIn: parent; name: parent.modelData; color: parent.open ? Theme.accent : Theme.fg }
                }
            }
            Row { // its colors
                clip: true
                width: root.tool && root.tool !== "blur" ? implicitWidth : 0
                visible: width > 0
                Behavior on width { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
                Repeater {
                    model: [Theme.live, Theme.warn, Theme.accent, Theme.fg]
                    Press {
                        required property color modelData
                        width: 26; height: 32
                        onPressed: root.ink = modelData
                        Rectangle {
                            anchors.centerIn: parent
                            readonly property bool mine: Qt.colorEqual(root.ink, parent.modelData)
                            width: mine ? 16 : 12; height: width; radius: width / 2; color: parent.modelData
                            Behavior on width { NumberAnimation { duration: Theme.fast } }
                        }
                    }
                }
            }
            Press { width: 32; height: 32; enabled: root.marks.length > 0; opacity: enabled ? 1 : 0.4; onPressed: root.undo(); onHoveredChanged: root.tip(hovered, this, "Undo, Ctrl+Z"); Ic { anchors.centerIn: parent; name: "undo"; color: Theme.fg } }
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
                    onHoveredChanged: root.tip(hovered, this, { Copy: "Ctrl+C", Save: "Ctrl+S", Text: "Copies the words in it, Ctrl+T", Record: "Films it, Ctrl+R" }[modelData])
                }
            }
            Press { width: 32; height: 32; onPressed: root.cancel(); onHoveredChanged: root.tip(hovered, this, "Close, Esc"); Ic { anchors.centerIn: parent; name: "x" } }
        }
    }
    // the name of what the mouse rests on
    property var tipped: null
    property string tipText
    function tip(on, what, words) { if (on) { tipText = words; tipped = what; } else if (tipped === what) tipped = null; }
    Rectangle {
        readonly property real middle: { pill.x; tools.width; return root.tipped ? root.tipped.mapToItem(root, root.tipped.width / 2, 0).x : 0; }
        visible: !!root.tipped
        x: Math.max(8, Math.min(root.width - width - 8, middle - width / 2))
        y: pill.y > root.height / 2 ? pill.y - height - 8 : pill.y + pill.height + 8
        width: words.implicitWidth + 20; height: 28; radius: Theme.r1
        color: Theme.press
        Label { id: words; anchors.centerIn: parent; text: root.tipText; font.pixelSize: Theme.small }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onPressed: root.cancel() }
}
