import QtQuick
import "."

// one line to type in
Rectangle {
    id: root
    property alias text: input.text
    property string hint
    property bool secret: false
    property bool wrong: false
    property alias typing: input.activeFocus
    signal accepted()
    signal edited()
    signal key(var event) // arrows and the like
    function focusIt() { input.forceActiveFocus(); }

    width: 220; height: 32
    radius: Theme.r1
    color: Theme.bg
    border { width: 1; color: wrong ? Theme.warn : input.activeFocus ? Theme.accent : Theme.lineStrong }
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: root.secret ? 36 : 10 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: root.secret && !eye.shown ? TextInput.Password : TextInput.Normal
        color: Theme.fg
        selectionColor: Theme.accentBg
        font { family: Theme.font; pixelSize: Theme.body }
        onAccepted: root.accepted()
        onTextEdited: root.edited()
        Keys.onPressed: e => root.key(e)
    }
    Label { visible: !input.text; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; text: root.hint; color: Theme.subtle }
    Press {
        id: eye
        property bool shown: false
        visible: root.secret
        anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
        width: 28; height: 28
        onPressed: shown = !shown
        Ic { anchors.centerIn: parent; name: eye.shown ? "eye-off" : "eye"; size: 16 }
    }
}
