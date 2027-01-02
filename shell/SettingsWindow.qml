import QtQuick
import Quickshell
import "ui"
import "svc"
import "settings"

FloatingWindow {
    id: root

    property string page
    signal picked(string page)
    property string spot // one setting on it that search found
    function go(id) { const [, page, ...rest] = id.split(":"); spot = ""; picked(page); spot = rest.join(":"); if (spot) Qt.callLater(show); }
    onSpotChanged: if (spot) Qt.callLater(show)
    // scrolls to it and lights it up for a moment
    function show() {
        if (!spot || !body.item) return;
        let on = body.item;
        for (const name of spot.split("/")) on = on && look(on, name);
        spot = "";
        if (!on) return;
        light.of = on;
        place.restart();
        lit.restart();
    }
    function look(item, name) {
        for (const one of item.children) {
            if (one.title === name && one.visible) return one;
            const deeper = look(one, name);
            if (deeper) return deeper;
        }
        return null;
    }

    title: "Settings"
    color: Theme.bg
    implicitWidth: 860
    implicitHeight: 660
    minimumSize: Qt.size(680, 480)

    Flickable { // a small window can't show them all
        id: pagesView
        width: 220; height: parent.height
        contentHeight: side.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: side
            x: 12; y: 12
            width: 196
            spacing: 2
            Label { text: "Settings"; height: 40; leftPadding: 10; font { pixelSize: 17; weight: Font.DemiBold } }
            Field {
                id: find
                property int current: 0
                readonly property var found: Pages.find(text).slice(0, 14)
                width: parent.width
                hint: "Search"
                onEdited: current = 0
                onAccepted: take(found[current])
                onKey: e => {
                    e.accepted = true;
                    if (e.key === Qt.Key_Down) current = Math.min(current + 1, found.length - 1);
                    else if (e.key === Qt.Key_Up) current = Math.max(0, current - 1);
                    else if (e.key === Qt.Key_Escape) text = "";
                    else e.accepted = false;
                }
                function take(it) { if (!it) return; root.go(it.id); text = ""; }
            }
            Item { width: 1; height: 6 }
            Repeater {
                model: find.text.trim() ? [] : Pages.pages
                Row36 {
                    required property var modelData
                    icon: modelData[1]
                    title: modelData[2]
                    open: root.page === modelData[0]
                    on: open
                    onPressed: root.picked(modelData[0])
                }
            }
            Repeater {
                model: find.text.trim() ? find.found : []
                Row36 {
                    required property var modelData
                    required property int index
                    icon: modelData.icon
                    title: modelData.name
                    open: index === find.current
                    onPressed: find.take(modelData)
                }
            }
            Label { visible: !!find.text.trim() && !find.found.length; leftPadding: 10; height: 36; text: "Nothing found"; color: Theme.subtle }
        }
    }
    Scroll { of: pagesView }
    Shortcut { sequences: [StandardKey.Find]; onActivated: find.focusIt() }
    Rectangle { x: 220; width: 1; height: parent.height; color: Theme.line }

    // the same top as every other window
    MouseArea {
        width: parent.width; height: top.height
        onPositionChanged: root.startSystemMove()
        onDoubleClicked: root.maximized = !root.maximized
    }
    Row {
        id: top
        anchors { right: parent.right; rightMargin: 6 }
        height: 44
        spacing: 2
        Repeater {
            model: ["subtract", root.maximized ? "squares" : "square", "x"]
            Press {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                width: 38; height: 32
                Ic { anchors.centerIn: parent; name: modelData; size: 16 }
                onPressed: modelData === "x" ? root.closed() : modelData === "subtract" ? root.minimized = true : root.maximized = !root.maximized
            }
        }
    }

    Scroll { of: view }
    Timer {
        id: place // once the page has its height
        interval: 60
        onTriggered: {
            const at = light.of.mapToItem(page, 0, 0);
            light.x = page.x + at.x; light.y = at.y; light.width = light.of.width; light.height = light.of.height;
            view.contentY = Math.max(0, Math.min(at.y - 80, view.contentHeight - view.height));
        }
    }
    Flickable {
        id: view
        Rectangle {
            id: light
            property Item of: null
            radius: Theme.r1; color: Theme.accentBg; opacity: 0
            SequentialAnimation {
                id: lit
                PauseAnimation { duration: 70 }
                NumberAnimation { target: light; property: "opacity"; to: 1; duration: Theme.fast }
                PauseAnimation { duration: 700 }
                NumberAnimation { target: light; property: "opacity"; to: 0; duration: 400 }
            }
            z: 1
        }
        anchors { fill: parent; leftMargin: 221; topMargin: top.height }
        contentHeight: page.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: page
            width: Math.min(620, parent.width - 48)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20
            Label { text: Pages.pages.find(p => p[0] === root.page)?.[2] ?? ""; font { pixelSize: 20; weight: Font.DemiBold } }
            Loader {
                id: body
                width: parent.width
                sourceComponent: ({ wifi, vpn, bluetooth, sound, display, battery, touchpad, keys, printers, defaults, date, account, access, about })[root.page] ?? wifi
                onLoaded: { view.contentY = 0; appear.restart(); Qt.callLater(root.show); }
                NumberAnimation { id: appear; target: body; property: "opacity"; from: 0; to: 1; duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }
            }
        }
    }

    Component { id: wifi; WifiPage {} }
    Component { id: vpn; VpnPage {} }
    Component { id: bluetooth; BluetoothPage {} }
    Component { id: sound; SoundPage {} }
    Component { id: display; DisplayPage {} }
    Component { id: battery; BatteryPage {} }
    Component { id: touchpad; PointerPage {} }
    Component { id: keys; KeysPage {} }
    Component { id: printers; PrintersPage {} }
    Component { id: defaults; DefaultsPage {} }
    Component { id: date; DatePage {} }
    Component { id: account; AccountPage {} }
    Component { id: access; AccessPage {} }
    Component { id: about; AboutPage {} }
}
