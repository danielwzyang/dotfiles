pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// what only the shell itself cares about
Singleton {
    id: root
    property alias clock24: kept.clock24
    property alias dates: kept.dates
    property alias wallpaper: kept.wallpaper // a path, empty is black
    property alias loud: kept.loud // sound can go over 100%
    property alias lockAfter: kept.lockAfter // minutes, 0 is never. the screen goes off half a minute later
    property alias sleepAfter: kept.sleepAfter // on battery
    property alias sleepPlugged: kept.sleepPlugged
    property alias button: kept.button // the power button: suspend, poweroff, lock or nothing
    property alias saver: kept.saver // battery saver under 20%
    property alias startup: kept.startup // apps that open after logging in
    property bool ready: false
    // any picture, also from another app. ones the shell can't read are turned into a jpg first
    function useWallpaper(path) { Run.script("system", ["wallpaper", path], got => { if (got.trim()) wallpaper = got.trim(); }); }
    IpcHandler { target: "wallpaper"; function set(path: string): void { root.useWallpaper(path); } }
    Process { // firefox and some others only tell gnome
        running: true
        command: ["gsettings", "monitor", "org.gnome.desktop.background"]
        stdout: SplitParser {
            onRead: line => {
                const at = /^picture-uri(?:-dark)?: ['"]file:\/\/(.+)['"]$/.exec(line);
                if (at) root.useWallpaper(decodeURIComponent(at[1]));
            }
        }
    }
    FileView {
        path: Quickshell.statePath("prefs.json")
        printErrors: false
        blockLoading: true
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: kept; property bool clock24: false; property string dates: "MM/dd/yyyy"; property string wallpaper: ""; property bool loud: false; property int lockAfter: 10; property int sleepAfter: 15; property int sleepPlugged: 0; property string button: "suspend"; property bool saver: true; property var startup: [] }
    }
}
