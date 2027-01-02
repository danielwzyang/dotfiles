import QtQuick
import "."

// clock, password, and what the laptop can do without one in the corner
Item {
    id: root

    property date now: new Date()
    property bool checking: false
    property string wrong: ""
    property string text: ""
    property string picture: ""
    property string battery: ""
    property string batteryIcon: "battery-5"
    signal typed(string text)
    signal enter()
    signal power(string what)

    property bool leaving: false // the power rows are open
    NumberAnimation on opacity { from: 0; to: 1; duration: 300; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } }

    MouseArea { anchors.fill: parent; onPressed: { root.leaving = false; field.forceActiveFocus(); } }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40
        width: 320

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Theme.time(root.now).replace(/ .*/, "")
            font { pixelSize: 96; weight: Font.Medium; features: ({ "tnum": 1 }) }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "dddd, MMMM d"); color: Theme.muted; font.pixelSize: 17 }
        Item { width: 1; height: 48 }
        Face { visible: !!root.picture; anchors.horizontalCenter: parent.horizontalCenter; size: 88; picture: root.picture }
        Item { visible: !!root.picture; width: 1; height: 20 }

        Rectangle {
            width: parent.width; height: 44
            radius: Theme.r2
            color: Theme.surface
            border { width: 1; color: root.wrong ? Theme.warn : field.activeFocus && !root.checking ? Theme.accent : Theme.lineStrong }

            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 14; rightMargin: 44 }
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                readOnly: root.checking
                echoMode: eye.shown ? TextInput.Normal : TextInput.Password
                color: root.checking ? Theme.subtle : Theme.fg
                selectionColor: Theme.accentBg
                font { family: Theme.font; pixelSize: Theme.large }
                text: root.text
                onTextEdited: root.typed(text)
                onAccepted: root.enter()
                Keys.onEscapePressed: root.typed("")
                Component.onCompleted: forceActiveFocus()
                // typing takes the place of the binding, so put what the lock says back by hand
                Connections { target: root; function onTextChanged() { if (field.text !== root.text) field.text = root.text; } }
            }
            Label { visible: !field.text; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Theme.subtle; font.pixelSize: Theme.large }
            Press {
                id: eye
                property bool shown: false
                visible: !!field.text && !root.checking
                onVisibleChanged: if (!visible) shown = false
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                width: 32; height: 32
                onPressed: shown = !shown
                Ic { anchors.centerIn: parent; name: eye.shown ? "eye-off" : "eye" }
            }
        }
        // always there, so nothing moves when it says something
        Label { anchors.horizontalCenter: parent.horizontalCenter; height: 36; verticalAlignment: Text.AlignVCenter; text: root.wrong || (root.checking ? "Checking" : " "); color: root.wrong ? Theme.warn : Theme.subtle }
    }

    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 16 }
        spacing: 12
        Row {
            visible: !!root.battery
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Ic { anchors.verticalCenter: parent.verticalCenter; name: root.batteryIcon; size: 22 }
            Label { anchors.verticalCenter: parent.verticalCenter; text: root.battery; color: Theme.muted }
        }
        Press {
            width: 40; height: 40; radius: Theme.r2
            open: root.leaving
            onPressed: root.leaving = !root.leaving
            Ic { anchors.centerIn: parent; name: "power"; size: 20 }
        }
    }
    Card {
        opacity: root.leaving ? 1 : 0
        visible: opacity > 0
        enabled: root.leaving
        transform: Translate { y: root.leaving ? 0 : 8; Behavior on y { NumberAnimation { duration: Theme.slow; easing { type: Easing.BezierSpline; bezierCurve: Theme.ease } } } }
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 16; bottomMargin: 64 }
        implicitWidth: 200
        Row36 { icon: "moon-star"; title: "Sleep"; onPressed: { root.leaving = false; root.power("suspend"); } }
        Row36 { icon: "rotate-ccw"; title: "Restart"; onPressed: root.power("reboot") }
        Row36 { icon: "power"; title: "Shut down"; onPressed: root.power("poweroff") }
    }
}
