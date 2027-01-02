pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what hyprland should do: size, screens, mouse, touchpad, keyboard. kept in a file that ../hypr/look.lua reads
Singleton {
    id: root

    property var values: ({ scale: "2", hz: "120", mirror: "0", speed: "0", natural: "1", tap: "1", mspeed: "0", maccel: "0", mscroll: "1", mnatural: "0", mleft: "0", caps: "escape", hold: "normal", pointer: "24", text: "1", still: "0", ttouch: "1", typing: "1", tscroll: "1", corner: "0", paste: "1", turn: "0", side: "right" })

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
