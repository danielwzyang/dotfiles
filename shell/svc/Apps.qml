pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// windows, newest first, and what the bar shows: pinned apps, then the other open ones
Singleton {
    id: root

    property var pinned: ["org.mozilla.firefox", "org.gnome.Ptyxis", "org.gnome.Nautilus"]
    property var recent: [] // toplevels in the order they were used
    readonly property var active: ToplevelManager.activeToplevel

    readonly property var bar: {
        const open = new Map();
        for (const w of ToplevelManager.toplevels.values) {
            const id = idOf(w);
            if (!open.has(id)) open.set(id, []);
            open.get(id).push(w);
        }
        const mine = pinned.map(p => entry(p)?.id ?? p);
        return [...mine, ...[...open.keys()].filter(id => !mine.includes(id))].map(id => ({
            id, image: image(id),
            running: open.has(id),
            active: !!active && active.activated && idOf(active) === id
        }));
    }

    function entry(id) { return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id); }
    function idOf(w) { return entry(w.appId)?.id ?? w.appId; }
    function image(id) {
        const name = id === "org.quickshell" ? "preferences-system" : entry(id)?.icon ?? id; // our settings window
        return name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, "application-x-executable");
    }
    function windowsOf(id) { return recent.filter(w => idOf(w) === id); }

    // opens it, comes back to it, or goes to its next window
    function press(id) {
        const all = windowsOf(id);
        if (!all.length) return launch(id);
        (active && active.activated && idOf(active) === id ? all[all.length - 1] : all[0]).activate();
    }
    function launch(id) { entry(id)?.execute(); }
    function closeAll(id) { windowsOf(id).forEach(w => w.close()); }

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
        return DesktopEntries.applications.values.filter(e => !e.noDisplay)
            .map(e => ({ e, s: want ? score(e) : 0, p: mine.includes(e.id) ? mine.indexOf(e.id) : 99 }))
            .filter(x => x.s < 9)
            .sort((a, b) => a.s - b.s || a.p - b.p || a.e.name.localeCompare(b.e.name))
            .slice(0, 7)
            .map(x => ({ id: x.e.id, name: x.e.name, image: image(x.e.id), note: "" }));
    }

    function track() {
        const all = ToplevelManager.toplevels.values;
        const kept = recent.filter(w => all.includes(w));
        const next = [...kept, ...all.filter(w => !kept.includes(w))];
        if (active && next.includes(active)) next.sort((a, b) => (b === active) - (a === active));
        recent = next;
    }
    onActiveChanged: track()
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
