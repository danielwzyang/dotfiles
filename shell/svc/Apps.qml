pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../ui"

// windows, newest first, and what the bar shows: pinned apps, then the other open ones
Singleton {
    id: root

    property var pinned: ["org.mozilla.firefox", "org.gnome.Ptyxis", "org.gnome.Nautilus"]
    property var recent: [] // toplevels in the order they were used
    // what hyprland says, the other list misses windows that come back from being put away
    readonly property var active: {
        const w = Hyprland.activeToplevel?.wayland ?? ToplevelManager.activeToplevel;
        return w && here(w) && !isAway(w) ? w : null;
    }

    // every workspace is its own desktop: nothing here shows a window of another one
    function here(w) {
        const now = Hyprland.focusedWorkspace, its = w.HyprlandToplevel.handle?.workspace;
        return !now || !its || its.id === now.id || its.name === "special:min" + now.id;
    }
    // the workspaces that have windows, minimized ones too
    readonly property var filled: [1, 2, 3, 4].filter(n => ToplevelManager.toplevels.values.some(w => {
        const its = w.HyprlandToplevel.handle?.workspace;
        return its && (its.id === n || its.name === "special:min" + n);
    }))
    // put away with the minimize button, see ../../hypr/windows.lua
    function isAway(w) { return /^special:min/.test(w.HyprlandToplevel.handle?.workspace?.name ?? ""); }
    // windows that are put away come last
    readonly property var windows: { const mine = recent.filter(here); return [...mine.filter(w => !isAway(w)), ...mine.filter(isAway)]; }
    // a window in front of a full screen video still wants the taskbar
    readonly property bool overVideo: windows.some(w => w.fullscreen) && !!active && !active.fullscreen

    readonly property var bar: {
        const open = new Map();
        for (const w of ToplevelManager.toplevels.values.filter(here)) {
            const id = idOf(w);
            if (!open.has(id)) open.set(id, []);
            open.get(id).push(w);
        }
        const mine = pinned.map(p => entry(p)?.id ?? p);
        return sorted([...mine, ...[...open.keys()].filter(id => !mine.includes(id))]).map(id => ({
            id, image: image(id),
            running: open.has(id),
            active: !!active && idOf(active) === id
        }));
    }

    // dragging an icon puts it somewhere else, what isn't in there yet comes last
    property var order: []
    function sorted(ids) {
        const place = id => order.includes(id) ? order.indexOf(id) : 999;
        return ids.map((id, i) => ({ id, i })).sort((a, b) => place(a.id) - place(b.id) || a.i - b.i).map(x => x.id);
    }
    function arrange(ids) {
        order = ids;
        const id = p => entry(p)?.id ?? p;
        const now = sorted(pinned.map(id)).map(i => pinned.find(p => id(p) === i));
        if (now.join() !== pinned.join()) { pinned = now; keep(); }
    }

    function entry(id) { return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id); }
    function idOf(w) { return entry(w.appId)?.id ?? w.appId; }
    readonly property var images: ({}) // finding one takes a while
    function image(id) {
        if (images[id]) return images[id];
        const found = look(id);
        if (entry(id)) images[id] = found; // right after starting the apps aren't known yet
        return found;
    }
    function look(id) {
        const name = id === "org.quickshell" ? "preferences-system" : entry(id)?.icon ?? id; // our settings window
        return name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, "application-x-executable");
    }
    function windowsOf(id) { return windows.filter(w => idOf(w) === id); }

    // opens it, comes back to it, goes to its next window, or puts its only one away
    function press(id) {
        const all = windowsOf(id);
        if (!all.length) return launch(id);
        if (!active || idOf(active) !== id) return show(all[0]);
        if (all.length > 1) show(all[all.length - 1]);
        else tell(active, "minimize");
    }
    function show(w) { if (isAway(w)) tell(w, "show"); else w.activate(); }
    function minimize(id) { windowsOf(id).filter(w => !isAway(w)).forEach(w => tell(w, "minimize")); }
    function tell(w, what) { Quickshell.execDetached(["hyprctl", "eval", `window_press("0x${w.HyprlandToplevel.address}", "${what}")`]); }
    // kept above the others with super+t, hyprland says which
    property var tops: ({})
    function keepTop(id) { const w = windowsOf(id)[0]; if (w) Quickshell.execDetached(["hyprctl", "eval", `window_top("0x${w.HyprlandToplevel.address}")`]); }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("rice-top,")) return;
            const [, key, on] = event.data.split(","), next = Object.assign({}, root.tops);
            if (on === "1") next[key] = true; else delete next[key];
            root.tops = next;
        }
    }
    Timer { running: true; interval: 500; onTriggered: Quickshell.execDetached(["hyprctl", "eval", "window_tops()"]) }
    function desktop() { Quickshell.execDetached(["hyprctl", "eval", "desktop_press()"]); }
    function launch(id) { entry(id)?.execute(); }
    function isPinned(id) { return pinned.some(p => (entry(p)?.id ?? p) === id); }
    // the same list gnome keeps, so both desktops show the same apps
    function pin(id) {
        pinned = isPinned(id) ? pinned.filter(p => (entry(p)?.id ?? p) !== id) : [...pinned, id];
        keep();
    }
    function keep() {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.shell", "favorite-apps", "[" + pinned.map(p => `'${p}.desktop'`).join(", ") + "]"]);
    }
    function closeAll(id) { windowsOf(id).forEach(w => w.close()); }

    // settings and actions, found by name next to the apps
    readonly property var extras: [
        ["page:wifi", "wifi", "Wifi", "internet network"], ["page:bluetooth", "bluetooth", "Bluetooth", "headphones mouse"],
        ["page:sound", "volume-2", "Sound", "volume microphone speaker output"], ["page:display", "sun", "Display", "brightness night light eye comfort blue warm scale size refresh hz resolution screen"],
        ["page:battery", "battery-5", "Battery", "power saver charge"], ["page:touchpad", "mouse-pointer-2", "Mouse and touchpad", "scroll speed pointer acceleration left handed"],
        ["page:keys", "keyboard", "Keyboard", "keys shortcuts caps lock escape repeat"], ["page:wifi", "settings", "Settings", "preferences"],
        ["more:", "settings", "More settings", "gnome printers users date time zone region language default apps accounts vpn accessibility about"],
        ["do:clipboard", "clipboard", "Clipboard history", "copy paste"], ["do:screenshot", "camera", "Screenshot", "capture snip text ocr"],
        ["do:record", "record", "Record the screen", "film video capture"], ["do:emoji", "emoji", "Emoji", "smiley symbols"],
        ["do:lock", "lock", "Lock", ""], ["do:suspend", "moon-star", "Sleep", "suspend"], ["do:reboot", "rotate-ccw", "Restart", "reboot"],
        ["do:poweroff", "power", "Shut down", "power off"], ["do:logout", "log-out", "Log out", "sign out"]]

    // 12*3.5 and the like, only numbers and signs get this far
    function sum(text) {
        if (!/^[\d\s.,()+*\/%^-]+$/.test(text) || !/\d\s*[+*\/%^-]\s*[\d(.-]/.test(text)) return [];
        try {
            const got = Function("return (" + text.replace(/,/g, "").replace(/\^/g, "**") + ")")();
            if (!isFinite(got)) return [];
            const said = String(+got.toPrecision(12));
            return [{ id: "copy:" + said, icon: "calculator", name: said, note: "Enter copies it" }];
        } catch (error) { return []; }
    }

    // what you use, every use counts a little less than the next one
    property alias used: kept.used
    property string last
    onActiveChanged: { track(); use(); }
    function use() {
        const id = active ? idOf(active) : "";
        if (!id || id === last || Theme.pace !== 1) return; // the test doesn't count
        last = id;
        const next = {};
        for (const key in used) if (used[key] > .1) next[key] = used[key] * .99;
        next[id] = (next[id] ?? 0) + 1;
        used = next;
    }
    FileView {
        path: Quickshell.statePath("used.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property var used: ({}) }
    }

    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.id !== "org.gnome.Settings") // ours is the one here
        .map(e => ({ e, n: e.name.toLowerCase() })).sort((a, b) => a.n < b.n ? -1 : a.n > b.n ? 1 : 0).map(x => x.e)
    // the icons of the first ones are read before search opens
    readonly property var warm: Instantiator {
        model: root.apps.length ? root.find("").map(x => x.image) : []
        Image { required property string modelData; source: modelData; sourceSize: Qt.size(48, 48) }
    }

    function find(text) {
        const want = text.trim().toLowerCase();
        const score = e => {
            const name = e.name.toLowerCase();
            if (name.startsWith(want)) return 0;
            if (name.split(/[\s-]+/).some(w => w.startsWith(want))) return 1;
            if (name.includes(want)) return 2;
            return e.keywords.some(k => k.toLowerCase().startsWith(want)) || e.genericName.toLowerCase().includes(want) ? 3 : 9;
        };
        const mine = bar.map(b => b.id);
        const more = want.length < 2 ? [] : extras.map(([id, icon, name, words]) => ({ id, icon, name, note: id.startsWith("page:") ? "Settings" : "",
            s: name.toLowerCase().startsWith(want) ? 0 : (name + " " + words).toLowerCase().split(" ").some(w => w.startsWith(want)) ? 2 : 9 }));
        return sum(text).concat(apps
            .map((e, n) => ({ e, n, s: want ? score(e) : 0, u: used[e.id] ?? 0, p: mine.includes(e.id) ? mine.indexOf(e.id) : 99 }))
            .filter(x => x.s < 9)
            .sort((a, b) => a.s - b.s || b.u - a.u || a.p - b.p || a.n - b.n)
            .map(x => ({ id: x.e.id, name: x.e.name, app: true, note: "", s: x.s }))
            .concat(more.filter(x => x.s < 9))
            .map((x, i) => Object.assign(x, { i })) // qml's sort mixes up equal ones in a long list
            .sort((a, b) => a.s - b.s || a.i - b.i)
            .slice(0, 7 - sum(text).length))
            .map(x => x.app ? Object.assign(x, { image: image(x.id) }) : x);
    }

    function track() {
        const all = ToplevelManager.toplevels.values;
        const kept = recent.filter(w => all.includes(w));
        let next = [...kept, ...all.filter(w => !kept.includes(w))];
        if (active && next.includes(active)) next = [active, ...next.filter(w => w !== active)];
        recent = next;
    }
    Connections { target: ToplevelManager.toplevels; function onValuesChanged() { root.track(); } }
    Component.onCompleted: track()

    Process {
        running: true
        command: ["gsettings", "get", "org.gnome.shell", "favorite-apps"]
        stdout: StdioCollector {
            onStreamFinished: {
                const ids = (text.match(/[^' \[]+\.desktop/g) ?? []).map(id => id.slice(0, -8));
                if (ids.length) root.pinned = ids;
            }
        }
    }
}
