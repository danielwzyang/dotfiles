import QtQuick
import Quickshell
import "../ui"
import "../svc"

Column {
    id: root
    property var now: ({})
    property var zones: []
    spacing: 20
    function refresh() { Run.script("system", ["date"], said => now = Run.table(said)); }
    Component.onCompleted: { refresh(); Run.script("system", ["zones"], said => zones = said.split("\n").filter(Boolean).map(z => [z, z.replace(/_/g, " ").split("/").reverse().join(", ")])); }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Group {
        Option { title: Theme.time(clock.date); note: Qt.formatDate(clock.date, "dddd, MMMM d, yyyy") }
        Option { title: "Clock"; Choice { options: [[false, "3:07 PM"], [true, "15:07"]]; value: Prefs.clock24; onPicked: to => Prefs.clock24 = to } }
        Option { title: "Date"; Choice { options: [["MM/dd/yyyy", "01/31/2027"], ["dd/MM/yyyy", "31/01/2027"], ["yyyy-MM-dd", "2027-01-31"]]; value: Prefs.dates; onPicked: to => Prefs.dates = to } }
    }
    Group {
        Option { title: "Set by itself"; note: "Takes the time from the internet"; Toggle { on: root.now.auto === "yes"; onPressed: Run.go(["timedatectl", "set-ntp", on ? "false" : "true"], () => root.refresh()) } }
        Drop { title: "Time zone"; search: true; options: root.zones; value: root.now.zone ?? ""; onPicked: to => Run.go(["timedatectl", "set-timezone", to], () => root.refresh()) }
    }
}
