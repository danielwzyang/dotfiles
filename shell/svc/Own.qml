pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// shortcuts you made yourself: [keys, app]. ../../hypr/keys.lua reads them from the same file
Singleton {
    id: root
    property var mine: []
    readonly property var taken: ({
        "SUPER": "QVZLIPEDT1234", "SUPER + SHIFT": "SR1234", "CTRL + ALT": ""
    })
    function why(mods, key) { // empty when it's free
        if (!/^[A-Z0-9]$/.test(key)) return "One letter or number";
        if (taken[mods].includes(key) || mine.some(m => m[0] === mods + " + " + key)) return "Already does something";
        return "";
    }
    function add(mods, key, app) { mine = [...mine, [mods + " + " + key, app]]; save(); }
    function remove(keys) { mine = mine.filter(m => m[0] !== keys); save(); }
    function save() { file.setText(mine.map(m => m.join("\t") + "\n").join("")); tell.restart(); }
    Timer { id: tell; interval: 60; onTriggered: Quickshell.execDetached(["hyprctl", "eval", "own_keys()"]) }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/rice-keys"
        printErrors: false
        onLoaded: root.mine = text().split("\n").filter(Boolean).map(l => l.split("\t"))
    }
}
