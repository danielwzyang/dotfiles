import QtQuick
import "."

// the taskbar. apps: [{id, name, image, running, active}], everything else is plain values
Rectangle {
    id: root

    property var apps: []
    property string open: "" // the panel that is open now: search, wifi, quick, calendar
    property string wifiIcon: "wifi"
    property bool signIn: false
    property string soundIcon: "volume-2"
    property string batteryIcon: "battery-5"
    property int batteryLevel: 0 // see Theme.charge
    property date now: new Date()
    property string charge: "" // 82%
    property bool usb: false // something that can be taken out
    property bool tray: false // apps that only have an icon
    property bool ready: false // nothing moves while it starts
    Timer { interval: 1000; running: true; onTriggered: root.ready = true }

    // an icon stays the same item when another app opens or closes, a new one would flash
    onAppsChanged: sync()
    ListModel { id: icons }
    property bool dragging: false
    function sync() {
        if (dragging) return;
        const ids = apps.map(a => a.id);
        for (let i = icons.count - 1; i >= 0; i--) if (!ids.includes(icons.get(i).key)) icons.remove(i);
        ids.forEach((id, i) => {
            let at = i;
            while (at < icons.count && icons.get(at).key !== id) at++;
            if (at === icons.count) icons.insert(i, { key: id }); else if (at !== i) icons.move(at, i, 1);
        });
    }

    // the middle of an app's icon
    function spot(id) {
        for (let i = 0; i < apps.length; i++) { const item = rows.itemAt(i); if (item?.key === id) return item.mapToItem(root, item.width / 2, 0).x; }
        return width / 2;
    }

    signal toggle(string panel)
    signal elsewhere() // a press on the bar itself
    signal appPressed(string id)
    signal appClosed(string id)
    signal appMenu(string id, real x)
    signal appHovered(string id, real x)
    signal appLeft()
    signal arranged(var ids) // after an icon was dragged
    property string recording: "" // how long already, 0:12
    property string note: ""
    signal recordingPressed()
    signal notePressed()
    signal desktop()
    signal soundTurned(int by) // the mouse wheel on the sound icon

    height: Theme.bar
    color: Theme.bg
    MouseArea { anchors.fill: parent; onPressed: root.elsewhere() }
    Rectangle { width: parent.width; height: 1; color: Theme.line }

    property int workspace: 1 // which of the four
    property var filled: [] // the ones with windows
    signal workspacePicked(int n)
    Row {
        x: 10; height: parent.height
        WheelHandler {
            property real far: 0
            onWheel: e => {
                far += e.angleDelta.y;
                if (Math.abs(far) < 120) return;
                const to = root.workspace + (far > 0 ? -1 : 1);
                far = 0;
                if (to >= 1 && to <= 4) root.workspacePicked(to);
            }
        }
        Repeater {
            model: 4
            Item {
                id: dot
                required property int index
                readonly property bool mine: index + 1 === root.workspace
                width: pill.width + 10; height: parent.height
                Rectangle {
                    id: pill
                    anchors.centerIn: parent
                    width: dot.mine ? 20 : 6; height: 6; radius: 3
                    color: dot.mine ? Theme.accent : over.hovered ? Theme.fg : root.filled.includes(dot.index + 1) ? Theme.muted : Theme.press
                    Behavior on width { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
                    Behavior on color { ColorAnimation { duration: Theme.slow } }
                }
                HoverHandler { id: over }
                MouseArea { anchors.fill: parent; onPressed: root.workspacePicked(dot.index + 1) }
            }
        }
    }

    Row {
        x: (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Behavior on x { enabled: root.ready; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        move: Transition { enabled: root.ready; NumberAnimation { properties: "x"; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
        add: Transition { enabled: root.ready; NumberAnimation { properties: "opacity,scale"; from: 0; to: 1; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }

        Press {
            width: 40; height: 40; radius: Theme.r2
            open: root.open === "search"
            onPressed: root.toggle("search")
            Ic { anchors.centerIn: parent; name: "search"; size: 22; color: root.open === "search" ? Theme.fg : Theme.muted }
        }

        Repeater {
            id: rows
            model: icons
            Press {
                id: app
                required property string key
                required property int index
                readonly property var modelData: root.apps.find(a => a.id === key) ?? ({})
                width: 40; height: 40; radius: Theme.r2
                open: !!modelData.active
                onPressed: if (!dragged) root.appPressed(modelData.id)
                onMiddlePressed: root.appClosed(modelData.id)
                onHoveredChanged: hovered && !root.dragging ? root.appHovered(key, mapToItem(root, width / 2, 0).x) : root.appLeft()

                // dragging: the icon follows the mouse and the others make room
                property var from: null // the mouse and the icon when it began
                property real pull: 0
                property bool dragged: false
                readonly property bool held: dragged && down
                property real shift: held ? from.icon + pull - from.mouse - x : 0
                Behavior on shift { enabled: !app.down; NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
                transform: Translate { x: app.shift }
                z: held ? 1 : 0
                onDownChanged: {
                    if (down) { from = null; dragged = false; return; }
                    if (!dragged) return;
                    root.dragging = false;
                    const ids = [];
                    for (let i = 0; i < icons.count; i++) ids.push(icons.get(i).key);
                    root.arranged(ids);
                }
                onMoved: at => {
                    if (!down) return;
                    if (!from) from = { mouse: at.x, icon: x };
                    if (!dragged && Math.abs(at.x - from.mouse) < 6) return;
                    pull = at.x;
                    if (!dragged) { dragged = root.dragging = true; root.appLeft(); }
                    const to = Math.max(0, Math.min(icons.count - 1, Math.floor((from.icon + pull - from.mouse + 22) / 44) - 1)); // search is first
                    if (to !== index) icons.move(index, to, 1);
                }
                onRightPressed: root.appMenu(modelData.id, mapToItem(root, width / 2, 0).x)

                Image {
                    anchors.centerIn: parent
                    width: 28; height: 28
                    sourceSize: Qt.size(56, 56)
                    source: parent.modelData.image ?? ""
                    scale: parent.down ? 0.88 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
                }
                Rectangle {
                    opacity: parent.modelData.running ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                    width: parent.modelData.active ? 14 : 4; height: 2; radius: 1
                    color: parent.modelData.active ? Theme.accent : Theme.faint
                    Behavior on width { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } }
                    Behavior on color { ColorAnimation { duration: Theme.slow } }
                }
            }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4

        Press {
            visible: !!root.note
            anchors.verticalCenter: parent.verticalCenter
            width: said.implicitWidth + 20; height: 36
            onPressed: root.notePressed()
            Label { id: said; anchors.centerIn: parent; text: root.note; color: Theme.muted; font.pixelSize: Theme.small }
        }
        Press {
            visible: !!root.recording
            anchors.verticalCenter: parent.verticalCenter
            width: films.implicitWidth + 20; height: 36
            onPressed: root.recordingPressed()
            Row {
                id: films
                anchors.centerIn: parent
                spacing: 8
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: parent.parent.hovered ? 2 : 5; color: Theme.live; Behavior on radius { NumberAnimation { duration: Theme.fast } } }
                Label { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hovered ? "Stop" : root.recording; font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
            }
        }
        Press {
            visible: root.tray
            width: 32; height: 36
            open: root.open === "tray"
            onPressed: root.toggle("tray")
            Ic { anchors.centerIn: parent; name: "chevron-up"; rotation: root.open === "tray" ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } } }
        }
        Press {
            visible: root.usb
            width: 36; height: 36
            open: root.open === "usb"
            onPressed: root.toggle("usb")
            Ic { anchors.centerIn: parent; name: "usb"; size: 20 }
        }
        Press {
            width: wifiRow.implicitWidth + 20; height: 36
            open: root.open === "wifi"
            onPressed: root.toggle("wifi")
            Row {
                id: wifiRow
                anchors.centerIn: parent
                spacing: 8
                Ic { anchors.verticalCenter: parent.verticalCenter; name: root.wifiIcon; size: 20; color: root.signIn ? Theme.warn : Theme.muted }
                Label { visible: root.signIn; anchors.verticalCenter: parent.verticalCenter; text: "Sign in"; color: Theme.warn; font.weight: Font.Medium }
            }
        }
        Press {
            width: quickRow.implicitWidth + 20; height: 36
            open: root.open === "quick"
            onPressed: root.toggle("quick")
            WheelHandler { property real far: 0; onWheel: e => { far += e.angleDelta.y; if (Math.abs(far) >= 120) { root.soundTurned(far > 0 ? 1 : -1); far = 0; } } }
            Row {
                id: quickRow
                anchors.centerIn: parent
                spacing: 10
                Ic { anchors.verticalCenter: parent.verticalCenter; name: root.soundIcon; size: 20 }
                Ic { anchors.verticalCenter: parent.verticalCenter; name: root.batteryIcon; size: 22; color: Theme.charge(root.batteryLevel) }
                Label { visible: !!root.charge; anchors.verticalCenter: parent.verticalCenter; text: root.charge; color: Theme.charge(root.batteryLevel); font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
            }
        }
        Press {
            width: clock.implicitWidth + 20; height: 40
            open: root.open === "calendar"
            onPressed: root.toggle("calendar")
            Column {
                id: clock
                anchors.centerIn: parent
                Label { anchors.right: parent.right; text: Theme.time(root.now); font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
                Label { anchors.right: parent.right; text: Qt.formatDate(root.now, Theme.dates); color: Theme.subtle; font { pixelSize: Theme.small; features: ({ "tnum": 1 }) } }
            }
        }
    }

    // the last bit of the bar shows the desktop, like on windows
    MouseArea {
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 8
        onClicked: root.desktop()
    }
}
