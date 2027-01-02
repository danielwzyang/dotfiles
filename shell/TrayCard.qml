import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "ui"

// apps that run without a window, and their menus
Card {
    id: root
    property string out: "" // whose menu is unfolded
    signal close()

    implicitWidth: 260
    Repeater {
        model: SystemTray.items
        Column {
            id: app
            required property var modelData
            width: parent.width
            Row36 {
                image: app.modelData.icon
                title: app.modelData.title || app.modelData.tooltipTitle || app.modelData.id
                spare: app.modelData.hasMenu ? 28 : 0
                open: root.out === app.modelData.id
                function menu() { root.out = root.out === app.modelData.id ? "" : app.modelData.id; }
                onPressed: { if (app.modelData.onlyMenu) return menu(); app.modelData.activate(); root.close(); }
                onRightPressed: if (app.modelData.hasMenu) menu()
                Press {
                    visible: app.modelData.hasMenu
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28
                    onPressed: parent.menu()
                    Ic { anchors.centerIn: parent; name: "chevron-down"; size: 14; rotation: parent.parent.open ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } } }
                }
            }
            Fold {
                shown: root.out === app.modelData.id
                TrayMenu { menu: app.modelData.hasMenu ? app.modelData.menu : null; onDone: root.close() }
            }
        }
    }
}
