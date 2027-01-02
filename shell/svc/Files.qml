pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// files and folders by name, for search. the list is made when search opens
Singleton {
    id: root

    property string wanted: ""
    property var found: []
    readonly property string script: Quickshell.shellPath("svc/files.sh")
    readonly property var kinds: ({
        pdf: "application-pdf", png: "image-x-generic", jpg: "image-x-generic", jpeg: "image-x-generic", webp: "image-x-generic", gif: "image-x-generic", svg: "image-x-generic", heic: "image-x-generic",
        mp4: "video-x-generic", mkv: "video-x-generic", mov: "video-x-generic", webm: "video-x-generic", mp3: "audio-x-generic", wav: "audio-x-generic", flac: "audio-x-generic", m4a: "audio-x-generic",
        zip: "application-zip", gz: "application-zip", xz: "application-zip", "7z": "application-zip", rar: "application-zip", doc: "application-msword", docx: "application-msword", odt: "application-msword",
        xls: "application-vnd.ms-excel", xlsx: "application-vnd.ms-excel", csv: "application-vnd.ms-excel", ods: "application-vnd.ms-excel", ppt: "application-vnd.ms-powerpoint", pptx: "application-vnd.ms-powerpoint", odp: "application-vnd.ms-powerpoint" })

    function refresh() { later.restart(); }
    Timer { id: later; interval: 250; onTriggered: list.running = true } // not while search opens
    function look(text) {
        wanted = text.trim();
        if (wanted.length > 1) soon.restart(); else { soon.stop(); found = []; }
    }
    // what was found for the letters before stays until the new answer is there, if it still fits
    function match(text) {
        const words = text.trim().toLowerCase().split(/\s+/);
        return text.trim().length < 2 ? [] : found.filter(f => words.every(w => f.name.toLowerCase().includes(w)));
    }
    // apps first, and always some room for files
    function join(others, text) {
        const files = match(text);
        return others.slice(0, 7 - Math.min(3, files.length)).concat(files).slice(0, 7);
    }
    function open(path) { Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/" + path]); }

    Timer { id: soon; interval: 40; onTriggered: root.ask() }
    function ask() {
        if (find.running || wanted.length < 2) return;
        find.asked = wanted;
        find.command = ["bash", script, "find", wanted];
        find.running = true;
    }
    Process {
        id: find
        property string asked
        stdout: StdioCollector {
            onStreamFinished: root.found = text.split("\n").filter(Boolean).map(line => {
                const at = line.indexOf("\t"), path = line.slice(at + 1), parts = path.split("/"), name = parts.pop();
                const kind = line[0] === "d" ? "folder" : root.kinds[name.split(".").pop().toLowerCase()] ?? "text-x-generic";
                return { id: "file:" + path, name, image: Quickshell.iconPath(kind, "text-x-generic"), note: parts.pop() ?? "Home" };
            })
        }
        onExited: if (asked !== root.wanted) Qt.callLater(root.ask)
    }
    Process { id: list; running: true; command: ["bash", root.script, "list"]; onExited: Qt.callLater(root.ask) }
}
