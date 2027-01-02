pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// wifi through nmcli, and whether this wifi wants a sign-in page first
Singleton {
    id: root

    property bool on: true
    property var networks: []
    property var names: [] // theirs, only new when they really are
    property string opened: "" // the network whose buttons are out
    property string asking: "" // the network whose password is wanted
    property string failed: ""
    property string joining: ""
    readonly property bool signIn: on && !!current && misses >= 2
    property bool watching: false // a wifi list is on screen
    readonly property var current: networks.find(n => n.connected) ?? null
    readonly property string icon: on && current ? bars(current) : "wifi-off"
    function bars(n) { return !(n.signal < 75) ? "wifi" : n.signal >= 50 ? "wifi-3" : n.signal >= 25 ? "wifi-2" : "wifi-1"; }

    function refresh() { list.running = true; }
    function toggle() {
        on = !on;
        run(["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }
    function pick(name) {
        const n = networks.find(n => n.name === name);
        failed = "";
        if (n.connected) { opened = opened === name ? "" : name; return; }
        opened = "";
        if ((n.secure || n.school) && !n.known) { asking = asking === name ? "" : name; return; }
        asking = "";
        joining = name;
        run(n.known ? ["nmcli", "connection", "up", "id", name] : ["nmcli", "device", "wifi", "connect", name]);
    }
    // a school or work wifi wants your name there too
    function enter(name, user, password) {
        failed = "";
        joining = name;
        Run.script("school", [name, user], (said, code) => {
            if (code) failed = "That didn't work, try again"; else asking = "";
            joining = "";
            refresh();
        }, password + "\n");
    }
    function join(name, password) {
        failed = "";
        joining = name;
        run(["nmcli", "device", "wifi", "connect", name, "password", password]);
    }
    function leave(name) { opened = ""; run(["nmcli", "connection", "down", "id", name]); }
    function forget(name) { opened = "";  run(["nmcli", "connection", "delete", "id", name]); }
    // both radios. coming back leaves bluetooth how it was
    readonly property bool plane: !on && !Sys.bluetooth
    property bool hadBlue: true
    function setPlane(to) {
        if (to) hadBlue = Sys.bluetooth;
        on = !to;
        run(["nmcli", "radio", "all", to ? "off" : "on"]);
        if (Sys.adapter) Sys.adapter.enabled = !to && hadBlue;
    }
    function openSignIn() { Quickshell.execDetached(["xdg-open", "http://detectportal.firefox.com/canonical.html"]); }
    function recheck() { misses = 0; check.running = true; } // after a vpn change
    function run(command) { act.running = false; act.command = command; act.running = true; }

    // nmcli -t puts a backslash before a : that is part of a name
    function cells(line) { return line.replace(/\\:/g, "\u0001").split(":").map(c => c.replace(/\u0001/g, ":").replace(/\\\\/g, "\\")); }

    Process {
        id: act
        onExited: code => {
            if (code && root.joining && root.asking) root.failed = "That didn't work, try again";
            if (!code) root.asking = "";
            root.joining = "";
            root.refresh();
            check.running = true;
        }
    }

    Process {
        id: list
        command: ["sh", "-c", "nmcli -t radio wifi; nmcli -t -f NAME,TYPE connection show; echo --; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [saved, seen] = text.split("--\n");
                if (seen === undefined) return;
                root.on = saved.startsWith("enabled");
                const known = saved.split("\n").map(root.cells).filter(c => /wireless/.test(c[1])).map(c => c[0]);
                const best = new Map();
                for (const [use, name, signal, security] of seen.split("\n").filter(Boolean).map(root.cells)) {
                    if (!name?.trim()) continue;
                    const n = { name, connected: use === "*", signal: +signal, secure: !!security && security !== "--", known: known.includes(name), school: /802\.1X/.test(security) };
                    const had = best.get(name);
                    if (!had || n.connected || (!had.connected && n.signal > had.signal)) best.set(name, n);
                }
                // while the list is open nothing moves under the mouse, new ones go last
                const was = root.watching ? root.names : [];
                const at = n => was.includes(n.name) ? was.indexOf(n.name) : 99;
                root.networks = [...best.values()].sort((a, b) => b.connected - a.connected || at(a) - at(b) || b.known - a.known || b.signal - a.signal);
                const names = root.networks.map(n => n.name);
                if (names.join("\n") !== root.names.join("\n")) root.names = names;
            }
        }
    }

    // two plain pages with a fixed answer: a wifi that wants a sign-in answers with its own page instead
    property int misses: 0
    Process {
        id: check
        command: ["sh", "-c", `nmcli -t -f TYPE,STATE device | grep -q '^wifi:connected' || { echo off; exit; }
for try in 'success http://detectportal.firefox.com/success.txt' 'Microsoft http://www.msftconnecttest.com/connecttest.txt'; do
  curl -s -m 5 "\${try#* }" | grep -q "^\${try%% *}" && { echo online; exit; }
done
echo signin`]
        stdout: StdioCollector {
            onStreamFinished: {
                // twice in a row, so a slow moment doesn't make it flash
                root.misses = text.trim() === "signin" ? root.misses + 1 : 0;
            }
        }
    }

    Timer { interval: root.watching ? 4000 : 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { interval: root.signIn || root.misses ? 5000 : 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: check.running = true }
}
