import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    spacing: 20
    property var kinds: ({})
    function refresh() {
        Run.script("defaults", ["list"], said => { const all = Run.table(said); for (const kind in all) { const [now, others] = all[kind].split("\t"); all[kind] = { now, all: (others ?? "").split(" ").filter(Boolean) }; } kinds = all; });
    }
    Component.onCompleted: refresh()
    property string opened: "" // the app whose buttons are out
    Group {
        title: "Opens with"
        Repeater {
            model: [["web", "Websites"], ["mail", "Mail"], ["folders", "Folders"], ["pdf", "PDFs"], ["pictures", "Pictures"], ["videos", "Videos"], ["music", "Music"], ["text", "Text and code"]]
            Drop {
                id: kind
                required property var modelData
                readonly property var it: root.kinds[modelData[0]] ?? ({ now: "", all: [] })
                title: modelData[1]
                ready: modelData[0] in root.kinds
                value: it.now
                options: [...new Set([it.now, ...it.all])].filter(id => id && Apps.entry(id)).map(id => [id, Apps.entry(id).name, Apps.image(id)])
                onPicked: to => Run.script("defaults", ["set", modelData[0], to], () => root.refresh())
            }
        }
    }
    Group {
        title: "Installed"
        Field { id: find; x: 10; width: parent.width - 20; hint: "Search your apps" }
        Item { width: 1; height: 6 }
        Repeater {
            model: ScriptModel { values: Apps.apps.filter(e => e.name.toLowerCase().includes(find.text.trim().toLowerCase())).map(e => e.id) }
            Column {
                id: app
                required property string modelData
                readonly property bool starts: Prefs.startup.includes(modelData)
                width: parent.width
                Row36 { height: 40; image: Apps.image(app.modelData); title: Apps.entry(app.modelData)?.name ?? ""; note: app.starts ? "Opens when you log in" : ""; open: root.opened === app.modelData; onPressed: root.opened = open ? "" : app.modelData }
                Fold {
                    shown: root.opened === app.modelData
                    Row {
                        x: 42; height: 44; spacing: 6
                        Button { anchors.verticalCenter: parent.verticalCenter; text: "Open"; onPressed: Apps.launch(app.modelData) }
                        Button { anchors.verticalCenter: parent.verticalCenter; text: app.starts ? "Don't open when I log in" : "Open when I log in"; onPressed: Prefs.startup = app.starts ? Prefs.startup.filter(id => id !== app.modelData) : [...Prefs.startup, app.modelData] }
                        Button { anchors.verticalCenter: parent.verticalCenter; text: "Uninstall"; onPressed: Quickshell.execDetached(["bash", Quickshell.shellPath("svc/apps.sh"), "remove", app.modelData]) }
                    }
                }
            }
        }
    }
}
