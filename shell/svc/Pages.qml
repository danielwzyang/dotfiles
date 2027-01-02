pragma Singleton
import QtQuick
import Quickshell

// the settings pages, and every single setting so search finds it. "Touchpad/Tap to click" is a box on the page and a row in it
Singleton {
    id: root
    readonly property var pages: [
        ["wifi", "wifi", "Wifi", "internet network"], ["vpn", "shield", "VPN", "v2raya openvpn wireguard proxy"], ["bluetooth", "bluetooth", "Bluetooth", "headphones"],
        ["sound", "volume-2", "Sound", "volume speaker"], ["display", "sun", "Display", "screen monitor"], ["battery", "battery-5", "Battery", "power charge"],
        ["touchpad", "mouse-pointer-2", "Mouse and touchpad", "pointer trackpad"], ["keys", "keyboard", "Keyboard", "shortcuts keys"], ["printers", "print", "Printers", "print scanner"],
        ["defaults", "apps", "Apps", "default open with uninstall"], ["date", "clock", "Date and time", "clock"], ["account", "person", "Account", "user"],
        ["access", "access", "Accessibility", ""], ["about", "info", "About", "pashell system"]]
    readonly property var all: [
        ["wifi", "Airplane mode", "", "flight offline"], ["wifi", "Hidden network", "", "wifi ssid"], ["wifi", "Hotspot", "", "share internet tethering"],
        ["vpn", "Add one from a file", "Add a vpn", "ovpn import"],
        ["sound", "Output", "Output device", "speakers headphones"], ["sound", "Microphone", "Microphone", "input mic"], ["sound", "Louder", "Louder than 100%", "volume boost test"],
        ["display", "Eye comfort", "", "night light blue warm"], ["display", "Size", "Size of everything", "scale zoom resolution"], ["display", "Refresh rate", "", "hz 60 120"],
        ["display", "Second screen", "", "projector monitor mirror hdmi"], ["display", "Where it stands", "Side of the second screen", "left right monitor arrange"], ["display", "How warm", "Warmth of eye comfort", "night light temperature"],
        ["display", "Turn the screen", "", "rotate orientation portrait"], ["display", "Wallpaper", "", "background picture"],
        ["battery", "Mode", "Battery mode", "power saver performance balanced"], ["battery", "Stop charging at 80%", "", "limit threshold"], ["battery", "Lock the screen", "", "idle screen off blank"], ["battery", "Sleep on battery", "", "suspend idle"], ["battery", "Sleep plugged in", "", "suspend idle"],
        ["battery", "Power button", "", "shut down"], ["battery", "Saver when it's low", "Battery saver by itself", "power automatic"],
        ["touchpad", "Mouse/Pointer speed", "Mouse speed", "sensitivity"], ["touchpad", "Mouse/Acceleration", "Mouse acceleration", ""], ["touchpad", "Mouse/Scroll speed", "", "wheel"],
        ["touchpad", "Mouse/Natural scrolling", "Reverse mouse wheel", "natural scrolling direction"], ["touchpad", "Mouse/Left-handed", "Left-handed mouse", "swap buttons"], ["touchpad", "Middle click pastes", "", "paste primary"], ["touchpad", "Touchpad/Touchpad", "Touchpad on or off", "disable"],
        ["touchpad", "Touchpad/Pointer speed", "Touchpad speed", "sensitivity"], ["touchpad", "Touchpad/Natural scrolling", "Touchpad scrolling", "natural reverse direction"], ["touchpad", "Touchpad/Tap to click", "", ""],
        ["touchpad", "Touchpad/Scroll speed", "Touchpad scroll speed", ""], ["touchpad", "Right click", "Touchpad right click", "corner two fingers"], ["touchpad", "Off while you type", "Touchpad off while you type", "palm disable"],
        ["keys", "Caps Lock key", "", "escape"], ["keys", "Holding a key", "Key repeat", "delay rate"],
        ["keys", "Your own", "Your own shortcuts", "custom keyboard app"], ["keys", "Windows", "Window shortcuts", ""], ["keys", "Screenshots", "Screenshot shortcuts", ""],
        ["defaults", "Opens with", "Default apps", "open with browser"], ["defaults", "Installed", "Uninstall apps", "remove installed startup login autostart"],
        ["printers", "Near you", "Add a printer", ""],
        ["date", "Clock", "24-hour clock", "am pm"], ["date", "Date", "Date format", ""], ["date", "Time zone", "", "region city"], ["date", "Set by itself", "Automatic time", "set by itself ntp"],
        ["account", "Picture", "Profile picture", "avatar face photo"], ["account", "Name", "Your name", ""], ["account", "Log in by itself", "", "automatic login password"], ["account", "Language", "", "region locale"], ["account", "Change your password", "", "login"],
        ["access", "Text size", "", "font bigger"], ["access", "Pointer size", "", "cursor mouse bigger"], ["access", "Animations", "", "motion"],
        ["about", "This laptop's name", "", "hostname"], ["about", "Updates", "", "upgrade fedora"], ["about", "Storage", "", "disk space free"], ["about", "Trash", "Empty the trash", "delete bin"]]
    readonly property var list: pages.map(([page, icon, name, words]) => ({ id: "page:" + page, icon, name, words, page: "" }))
        .concat(all.map(([page, spot, name, words]) => { const of = pages.find(p => p[0] === page); return { id: "page:" + page + ":" + spot, icon: of[1], name: name || spot.split("/").pop(), words, page: of[2] }; }))

    // 0 is the best, 9 doesn't fit
    function score(it, want) {
        const name = it.name.toLowerCase();
        if (name.startsWith(want)) return it.page ? 1 : 0;
        const words = want.split(/\s+/), has = (name + " " + it.words).toLowerCase().split(/[\s-]+/);
        return words.every(w => has.some(h => h.startsWith(w))) ? it.page ? 3 : 2 : 9;
    }
    function find(text) {
        const want = text.trim().toLowerCase();
        if (!want) return [];
        return list.map((it, i) => ({ it, i, s: score(it, want) })).filter(x => x.s < 9).sort((a, b) => a.s - b.s || a.i - b.i).map(x => x.it);
    }
}
