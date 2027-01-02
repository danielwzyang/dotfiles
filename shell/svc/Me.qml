pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// who is logged in: name and picture, for the account page. not on the lock screen, he wants it only where he logs in
Singleton {
    id: root
    property var it: ({}) // name, user, language, picture, auto
    property string picture // empty while it changes, so the new one under the same name is read
    property string wrong
    function refresh() {
        Run.script("system", ["account"], got => { it = Run.table(got); picture = ""; Qt.callLater(() => picture = it.picture ? "file://" + it.picture : ""); });
    }
    function choose() { Run.go(["python3", Quickshell.shellPath("svc/pick.py"), "Choose your picture"], got => { if (got.trim()) put(got.trim()); }); }
    function put(path) { wrong = ""; Run.script("system", ["set-picture", path], (got, code) => { wrong = code ? "Couldn't use that picture" : ""; refresh(); }); }
    Component.onCompleted: refresh()
}
