pragma Singleton
import QtQuick
import Quickshell

// a few words in the bar for a moment, a press opens the file they are about
Singleton {
    id: root
    property string text: ""
    property string file: ""
    function say(words, path) { file = path ?? ""; text = words; gone.restart(); }
    function open() { if (file) Quickshell.execDetached(["xdg-open", file]); text = ""; }
    Timer { id: gone; interval: 5000; onTriggered: root.text = "" }
}
