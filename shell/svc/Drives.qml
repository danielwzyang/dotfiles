pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what is plugged in and can be taken out again, see drives.sh
Singleton {
    id: root

    property var drives: [] // [{dev, name, size, volumes: [{dev, name, size}]}]
    property string ejecting: ""
    property string wrong: "" // the one that didn't open or is still in use
    property string why: ""
    property bool known: false // after the first look, so only what comes later is new
    property string out: "" // ejected but still in its slot, like a card
    signal plugged()

    function open(dev) { if (act.running) return; wrong = ""; act.what = dev; act.command = ["bash", script, "open", dev]; act.running = true; }
    function eject(dev) { if (act.running) return; wrong = ""; act.what = ejecting = dev; act.command = ["bash", script, "eject", dev]; act.running = true; }

    readonly property string script: Quickshell.shellPath("svc/drives.sh")
    Process {
        id: act
        property string what
        onExited: code => {
            const leaves = !!root.ejecting;
            root.ejecting = "";
            if (code) { root.wrong = what; root.why = leaves ? "Still in use" : "Didn't open"; }
            else if (leaves) { root.out = what; root.drives = root.drives.filter(d => d.dev !== what); Note.say("Safe to take out"); }
            soon.restart();
        }
    }

    Process {
        id: watch
        running: true
        command: ["bash", root.script, "watch"]
        stdout: SplitParser { onRead: soon.restart() }
        onExited: again.restart()
    }
    Timer { id: again; interval: 10000; onTriggered: watch.running = true }
    Timer { id: soon; interval: 400; onTriggered: list.running = true }
    Process {
        id: list
        running: true
        command: ["bash", root.script, "list"]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }

    function read(text) {
        let disks;
        try { disks = JSON.parse(text).blockdevices; } catch (error) { return; }
        const flat = d => (d.children ?? []).reduce((all, c) => all.concat(flat(c)), [d]);
        const size = bytes => bytes >= 1e12 ? (bytes / 1e12).toFixed(1) + " TB" : bytes >= 1e9 ? Math.round(bytes / 1e9) + " GB" : Math.round(bytes / 1e6) + " MB";
        const found = disks.filter(d => d.type === "disk" && +d.size > 0 && (d.tran === "usb" || d.hotplug || d.rm || /mmcblk\d+$/.test(d.name))
                && !flat(d).some(p => /^(\/|\/boot.*|\/home|\[SWAP\])$/.test(p.mountpoint ?? "")))
            .map(d => {
                const name = [d.vendor, d.model].map(s => (s ?? "").trim()).filter(Boolean).join(" ") || (d.tran === "usb" ? "USB drive" : "Memory card");
                const volumes = flat(d).filter(p => p.fstype && !/^(swap|LVM2_member|linux_raid_member)$/.test(p.fstype) && !/^(EFI System|Microsoft reserved)$/.test(p.parttypename ?? "") && p.type !== "crypt")
                    .map(p => ({ dev: p.name, name: p.label || "", size: size(+p.size) }));
                return { dev: d.name, name: volumes.length === 1 && volumes[0].name || name, size: size(+d.size), volumes };
            });
        const at = found.findIndex(d => d.dev === out);
        if (at < 0) out = ""; else found.splice(at, 1);
        const was = drives.map(d => d.dev + d.size);
        const fresh = known && found.some(d => !was.includes(d.dev + d.size) && d.dev !== ejecting);
        if (!found.some(d => wrong.startsWith(d.dev))) wrong = "";
        // the same list stays the same rows
        if (JSON.stringify(found) !== JSON.stringify(drives)) drives = found;
        known = true;
        if (fresh) plugged();
    }
}
