import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    readonly property var mine: Me.it
    property var languages: []
    property string said: ""
    property bool well: false
    spacing: 20
    function refresh() { Me.refresh(); }
    Component.onCompleted: {
        refresh();
        Run.script("system", ["languages"], got => languages = got.split("\n").filter(Boolean).map(l => {
            const to = Qt.locale(l.split(".")[0]);
            return [l, to.nativeLanguageName.charAt(0).toUpperCase() + to.nativeLanguageName.slice(1) + ", " + to.nativeTerritoryName];
        }).sort((a, b) => a[1] < b[1] ? -1 : a[1] > b[1] ? 1 : a[0] < b[0] ? -1 : 1));
    }
    function change() {
        if (!old.text || !fresh.text) return;
        if (fresh.text !== again.text) { well = false; said = "The two new ones aren't the same"; return; }
        said = "Changing";
        Run.script("system", ["password"], (got, code) => {
            well = !code;
            said = code ? "Didn't work: the old one is wrong, or the new one is too easy" : "Changed";
            if (!code) old.text = fresh.text = again.text = "";
        }, old.text + "\n" + fresh.text + "\n" + again.text + "\n");
    }
    Group {
        Option {
            height: 84
            title: "Picture"
            note: Me.wrong || "On the lock screen and where you log in"
            Button { anchors.verticalCenter: parent.verticalCenter; visible: !!Me.picture; text: "Remove"; onPressed: Me.put("") }
            Button { anchors.verticalCenter: parent.verticalCenter; text: Me.picture ? "Change" : "Choose"; onPressed: Me.choose() }
            Face { size: 60; picture: Me.picture; name: root.mine.name || root.mine.user || "" }
        }
        Option {
            title: "Name"
            note: "Your user is " + (root.mine.user ?? "")
            Field { id: name; text: root.mine.name ?? ""; onAccepted: Run.script("system", ["set-name", text], () => root.refresh()) }
            Button { visible: name.text !== (root.mine.name ?? "") && !!name.text; text: "Save"; onPressed: name.accepted() }
        }
        Drop { title: "Language"; note: "Changes after you log out and in"; search: true; options: root.languages; value: root.mine.language ?? ""; onPicked: to => Run.script("system", ["set-language", to], () => root.refresh()) }
        Option { title: "Log in by itself"; note: "No password when the laptop starts, so anyone can get in"; Toggle { on: root.mine.auto === "true"; onPressed: Run.script("system", ["set-auto", on ? "false" : "true"], () => root.refresh()) } }
    }
    Group {
        title: "Change your password"
        Column {
            x: 10; topPadding: 6; bottomPadding: 6; spacing: 8
            Field { id: old; width: 280; secret: true; hint: "The one you have now"; onEdited: root.said = ""; onAccepted: fresh.focusIt() }
            Field { id: fresh; width: 280; secret: true; hint: "New one"; onEdited: root.said = ""; onAccepted: again.focusIt() }
            Field { id: again; width: 280; secret: true; hint: "New one again"; onEdited: root.said = ""; onAccepted: root.change() }
            Row {
                spacing: 12
                Button { text: "Change"; enabled: !!old.text && !!fresh.text && !!again.text; opacity: enabled ? 1 : 0.4; onPressed: root.change() }
                Label { height: 32; text: root.said; color: root.well || root.said === "Changing" ? Theme.muted : Theme.warn }
            }
        }
    }
}
