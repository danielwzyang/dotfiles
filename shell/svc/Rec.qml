pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// films the screen, see record.sh
Singleton {
    id: root
    readonly property bool running: run.running
    property int seconds: -1 // -1 until it really films
    readonly property bool ending: run.running && !run.stdinEnabled
    readonly property string time: ending ? "Saving" : seconds < 0 ? "0:00" : Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    property string file: ""

    function start(area) {
        if (run.running) return;
        seconds = -1;
        file = "";
        run.command = ["bash", Quickshell.shellPath("svc/record.sh"), area];
        run.stdinEnabled = true;
        run.running = true;
    }
    function stop() { run.stdinEnabled = false; } // it films until its input closes, so a crash ends it too
    Timer { interval: 1000; repeat: true; running: root.running && root.seconds >= 0 && run.stdinEnabled; onTriggered: root.seconds++ }
    Process {
        id: run
        stdout: SplitParser { onRead: line => { if (line === "started") root.seconds = 0; else root.file = line; } }
        onExited: root.file ? Note.say("Saved in Videos", root.file) : Note.say("Recording didn't work")
    }
}
