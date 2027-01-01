pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what hyprland should do: size, refresh rate, touchpad. kept in a file that ../hypr/look.lua reads
Singleton {
    id: root

    property var values: ({ scale: "2", hz: "120", speed: "0", natural: "1", tap: "1" })
    readonly property real speed: +values.speed

    function set(key, to) {
        values = Object.assign({}, values, { [key]: String(to) });
        soon.restart();
    }

    Timer {
        id: soon
        interval: 60
        onTriggered: {
            file.setText(Object.entries(root.values).map(([k, v]) => k + "=" + v + "\n").join(""));
            Quickshell.execDetached(["sh", "-c", "sleep .05; hyprctl eval 'look()'"]);
        }
    }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/rice-look"
        printErrors: false
        onLoaded: {
            const read = {};
            for (const line of text().split("\n")) { const [k, v] = line.split("="); if (v) read[k] = v; }
            root.values = Object.assign({}, root.values, read);
        }
    }
}
