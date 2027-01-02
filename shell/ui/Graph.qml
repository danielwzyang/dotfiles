import QtQuick
import "."

// how full the battery was in the last day. points: [minutes ago, percent, charging], oldest first
Item {
    id: root
    property var points: []
    property date now: new Date()

    width: parent ? parent.width : 400
    height: 168
    readonly property real span: Math.max(180, Math.min(1440, points.length ? points[0][0] : 0)) // at least three hours
    readonly property var near: {
        if (!mouse.containsMouse || !points.length) return null;
        const ago = (1 - (mouse.mouseX - paper.x) / paper.width) * span;
        return points.reduce((best, p) => Math.abs(p[0] - ago) < Math.abs(best[0] - ago) ? p : best);
    }
    readonly property var hours: {
        const every = span > 960 ? 6 : span > 480 ? 3 : 1, found = [0], room = span / 12; // not on top of each other or of the edge
        const at = new Date(now);
        at.setMinutes(0, 0, 0);
        at.setHours(at.getHours() - at.getHours() % every);
        for (let t = at.getTime(); ; t -= every * 3600000) {
            const ago = (now.getTime() - t) / 60000;
            if (ago > span - room / 2) return found;
            if (ago > room) found.push(ago);
        }
    }
    onPointsChanged: paper.requestPaint()
    onSpanChanged: paper.requestPaint()

    Repeater {
        model: [100, 50, 0]
        Item {
            id: line
            required property int modelData
            x: 10; y: paper.y + paper.height * (1 - modelData / 100); width: root.width - 20
            Rectangle { width: paper.width; height: 1; color: Theme.line }
            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: line.modelData + "%"; color: Theme.subtle; font.pixelSize: Theme.small }
        }
    }
    Canvas {
        id: paper
        x: 10; y: 14
        width: root.width - 60; height: root.height - 48
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const at = p => [width * (1 - p[0] / root.span), height * (1 - p[1] / 100)];
            // one piece for every time it was plugged in or not. nothing in between when the laptop was off
            let piece = [];
            const draw = () => {
                if (piece.length > 1) {
                    const color = piece[1][2] ? Theme.accent : Theme.muted;
                    c.beginPath();
                    piece.map(at).forEach(([x, y], i) => i ? c.lineTo(x, y) : c.moveTo(x, y));
                    c.strokeStyle = color; c.lineWidth = 2; c.lineJoin = "round"; c.stroke();
                    c.lineTo(at(piece[piece.length - 1])[0], height); c.lineTo(at(piece[0])[0], height);
                    c.fillStyle = Qt.alpha(color, .12); c.fill();
                }
                piece = [];
            };
            for (const p of root.points.filter(p => p[0] <= root.span)) {
                const last = piece[piece.length - 1];
                if (last && last[0] - p[0] > 45 && Math.abs(last[1] - p[1]) > 1) draw();
                else if (last && piece.length > 1 && last[2] !== p[2]) { draw(); piece.push(last); }
                piece.push(p);
            }
            draw();
        }
    }
    Repeater {
        model: root.hours
        Label {
            required property var modelData // minutes ago, on a whole hour
            x: paper.x + paper.width * (1 - modelData / root.span) - width / 2
            y: root.height - 26
            text: modelData ? Theme.hour(new Date(root.now.getTime() - modelData * 60000)) : "Now"
            color: Theme.subtle; font.pixelSize: Theme.small
        }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    Rectangle {
        visible: !!root.near
        readonly property real along: root.near ? paper.x + paper.width * (1 - root.near[0] / root.span) : 0
        x: along; y: paper.y; width: 1; height: paper.height
        color: Theme.lineStrong
        Rectangle { x: -3.5; y: root.near ? paper.height * (1 - root.near[1] / 100) - 4 : 0; width: 8; height: 8; radius: 4; color: root.near?.[2] ? Theme.accent : Theme.fg }
        Rectangle {
            x: Math.max(-parent.along + 10, Math.min(paper.x + paper.width - parent.along - width, -width / 2)); y: -6
            width: said.implicitWidth + 16; height: 24; radius: Theme.r1
            color: Theme.press
            Label { id: said; anchors.centerIn: parent; text: root.near ? Math.round(root.near[1]) + "% at " + Theme.time(new Date(root.now.getTime() - root.near[0] * 60000)) : ""; font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
        }
    }
}
