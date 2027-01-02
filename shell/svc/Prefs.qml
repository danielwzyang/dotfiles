pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what only the shell itself cares about: the clock and the wallpaper
Singleton {
    id: root
    property alias clock24: kept.clock24
    property alias dates: kept.dates
    property alias wallpaper: kept.wallpaper // a path, empty is black
    property bool ready: false
    FileView {
        path: Quickshell.statePath("prefs.json")
        printErrors: false
        blockLoading: true
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property bool clock24: false; property string dates: "MM/dd/yyyy"; property string wallpaper: "" }
    }
}
