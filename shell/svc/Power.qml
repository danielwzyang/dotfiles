pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what the battery page shows, see power.py
Singleton {
    id: root

    property var points: [] // [minutes ago, percent, charging], oldest first
    property var apps: [] // [{name, image, share}]
    property real since: -1 // minutes without the charger
    function refresh() { show.running = true; }
    function start() {} // it counts from when something uses it

    readonly property string script: Quickshell.shellPath("svc/power.py")
    Timer { running: Sys.hasBattery; repeat: true; triggeredOnStart: true; interval: 120000; onTriggered: note.running = true }
    Process { id: note; command: ["python3", root.script, "note"] }
    Process {
        id: show
        command: ["python3", root.script, "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                let got;
                try { got = JSON.parse(text); } catch (error) { return; }
                root.points = got.points;
                root.since = got.since;
                const all = got.apps.reduce((sum, a) => sum + a[1], 0) || 1;
                root.apps = got.apps.slice(0, 5).filter(a => a[1] / all >= .01).map(([id, used]) => {
                    const fixed = { desktop: "The desktop itself", system: "The system" }[id];
                    const program = id.replace(/-(server|bin)$/, "");
                    const entry = fixed ? null : Apps.apps.find(e => e.command?.[0]?.split("/").pop() === program) ?? Apps.entry(id);
                    return { name: fixed ?? entry?.name ?? id, image: fixed ? "" : Apps.image(entry?.id ?? id), icon: id === "desktop" ? "app-window" : "settings", share: used / all };
                });
            }
        }
    }
}
