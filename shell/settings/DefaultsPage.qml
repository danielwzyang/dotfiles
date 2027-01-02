import QtQuick
import Quickshell
import "../ui"
import "../svc"

Group {
    id: root
    property var kinds: ({})
    function refresh() {
        Run.script("defaults", ["list"], said => { const all = Run.table(said); for (const kind in all) { const [now, others] = all[kind].split("\t"); all[kind] = { now, all: (others ?? "").split(" ").filter(Boolean) }; } kinds = all; });
    }
    Component.onCompleted: refresh()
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
