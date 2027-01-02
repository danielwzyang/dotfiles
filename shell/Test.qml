import QtQuick
import Quickshell
import Quickshell.Io
import "ui"
import "svc"

// what ../test.py asks the shell to do and to tell, one line of json each way. through a program that stays, because starting `qs ipc`
// for every question takes longer than the answer. the test makes it
Scope {
    id: root
    property var shell
    property var card // the open menu, a function
    property var shot
    property var overview
    property var switcher
    property var clipboard
    property var meter
    property var battery
    property var previews
    property var emoji
    property var snap
    property var beside
    property var nap

    IpcHandler {
        target: "test"
        function begin(): void { line.connected = true; } // not "listen", that means something else to `qs ipc`
        function ask(asked: string): string { return root.answer(asked); } // the slow way, if there is no socket
    }
    function answer(asked) {
        try {
            const [name, ...rest] = JSON.parse(asked);
            return JSON.stringify({ got: can[name](...rest) ?? null });
        } catch (error) { return JSON.stringify({ wrong: String(error) }); }
    }
    Socket {
        id: line
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/rice-test"
        onConnectedChanged: if (!connected) root.stop()
        parser: SplitParser { onRead: asked => { line.write(root.answer(asked) + "\n"); line.flush(); } }
    }
    function stop() { // also when the test was killed
        Theme.pace = 1;
        frames.stop();
    }

    // how evenly the frames come while something moves
    FrameAnimation { id: frames; property var times: []; onTriggered: if (currentFrame) times.push(Math.round(frameTime * 1000)) }

    readonly property var can: ({
        pace: to => { Theme.pace = to; },
        time: () => { frames.times = []; frames.restart(); },
        timed: () => { frames.stop(); return frames.times; },
        panel: () => shell.panel,
        menu: name => { shell.panel = name; },
        appMenu: id => { shell.menuApp = id; shell.menuAt = 800; shell.panel = "app"; },
        devices: () => { card().listing = true; },
        power: () => { card().leaving = true; },
        battery: () => ({ points: Power.points.length, apps: Power.apps.length, since: Power.since }),
        finding: () => { const t = Date.now(); for (let i = 0; i < 10; i++) Apps.find(""); return (Date.now() - t) / 10; },
        icons: () => Apps.bar.filter(b => b.id !== "org.quickshell" && (!Apps.entry(b.id) || !b.image.includes(Apps.entry(b.id).icon))).map(b => b.id),
        month: by => { card().go(by); },
        type: text => { card().text = text; },
        found: () => card().results.map(r => r.name),
        page: name => { shell.page = name; shell.openSettings(); },
        closeSettings: () => shell.closeSettings(),
        sample: name => {
            if (name === "overview") { overview.sample = true; shell.panel = "overview"; }
            if (name === "clipboard") shell.panel = "sample";
            if (name === "battery") battery.sample = true;
            if (name === "meter") meter.showLevel("volume-2", .65);
        },
        rest: () => { shell.panel = ""; battery.sample = false; switcher.windows = []; shot.finish("cancel"); },
        switching: () => switcher.windows.length,
        overview: () => overview.told(),
        go: n => overview.leave(n),
        snip: (what, x, y, width, height) => shot.take(what, Qt.rect(x, y, width, height)),
        choose: (x, y, width, height) => shot.choose(Qt.rect(x, y, width, height)),
        draw: (tool, points) => shot.draw(tool, points),
        rested: id => previews.hover(id, 800),
        preview: () => ({ app: previews.app, windows: previews.windows.length }),
        unrested: () => previews.close(),
        emoji: text => { emoji.card.text = text; return emoji.card.results.slice(0, 5).map(e => e?.emoji); },
        useEmoji: () => emoji.card.use(emoji.card.results[0]),
        snapping: () => snap.visible,
        snapTo: (parts, index) => snap.card.pick(parts, index),
        beside: () => beside.visible ? beside.windows.length : 0,
        pickBeside: index => beside.pick(index),
        recording: () => ({ running: Rec.running, seconds: Rec.seconds, file: Rec.file, note: Note.text }),
        clips: () => clipboard.count,
        volume: (to, muted) => { Sys.speaker.volume = to; Sys.speaker.muted = muted; },
        brightness: to => Sys.setBrightness(to),
        awake: to => { Sys.awake = to; },
        nap: to => { nap.trying = to; },
        napped: () => nap.slept,
        drives: () => ({ known: Drives.known, drives: Drives.drives }),
        vpns: () => Vpn.all.map(v => ({ name: v.id === "v2raya" ? v.id : "other", on: v.on })),
        eyes: () => Sys.toggleNightLight(),
        settings: all => { for (const key in all) Desk.set(key, all[key]); },
        missing: names => names.filter(n => !Quickshell.iconPath(n, true)),
        state: () => ({
            sound: !!Sys.speaker, volume: Sys.speaker?.volume ?? 0, muted: Sys.muted, mic: !!Sys.mic, micMuted: Sys.mic?.muted ?? false,
            brightness: Sys.brightness, eyes: Sys.nightLight, battery: Sys.hasBattery, charge: Sys.charge, bluetooth: !!Sys.adapter,
            networks: Net.networks.length, wifi: !!Net.current, signIn: Net.signIn, settings: Desk.values, bar: Apps.bar.length
        })
    })
}
