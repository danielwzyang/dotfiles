pragma Singleton
import QtQuick

// patel's tokens (patel.css), with its own blue as the accent
QtObject {
    readonly property color black: "#000000"
    readonly property color bg: "#141311"
    readonly property color surface: "#1b1a17"
    readonly property color raised: "#24221e"
    readonly property color hover: "#2c2a25"
    readonly property color press: "#35322c"
    readonly property color line: "#14fff8eb"
    readonly property color lineStrong: "#26fff8eb"
    readonly property color fg: "#efece6"
    readonly property color muted: "#b3aea5"
    readonly property color subtle: "#8f8a81"
    readonly property color faint: "#6b675f"
    readonly property color accent: "#82b1f0"
    readonly property color accentBg: "#2e82b1f0"
    readonly property color warn: "#e0b060"
    readonly property color live: "#e5675e" // recording, and a battery that is nearly empty
    function charge(level) { return level === 2 ? live : level === 1 ? warn : muted; }
    readonly property color warnBg: "#24e0b060"
    readonly property color track: "#1ffff8eb"
    readonly property color scrim: "#99080706"

    // how the clock looks, a setting
    property bool clock24: false
    property string dates: "MM/dd/yyyy"
    function time(at) { return Qt.formatTime(at, clock24 ? "HH:mm" : "h:mm AP"); }
    function hour(at) { return Qt.formatTime(at, clock24 ? "HH:mm" : "h AP"); }

    readonly property string font: "Geist"
    readonly property int small: 12
    readonly property int body: 13
    readonly property int large: 15

    readonly property int r1: 6
    readonly property int r2: 8
    readonly property int r3: 12

    readonly property int bar: 48
    readonly property int row: 36
    property real pace: 1 // 0 is no animations and 3 slow ones, for ../../test.py
    property bool still: false // no animations, a setting
    readonly property int fast: still ? 0 : 120 * pace
    readonly property int slow: still ? 0 : 180 * pace
    readonly property int zoom: still ? 0 : 240 * pace // a whole screen
    readonly property var ease: [0.2, 0, 0, 1, 1, 1] // patel's one curve
}
