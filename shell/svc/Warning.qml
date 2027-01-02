import QtQuick

QtObject {
    id: root
    property bool discharging: false
    property real charge: 1
    property int shown: 0
    property int last: 0

    function check() {
        if (!discharging) {
            shown = last = 0;
            hide.stop();
        } else if (charge <= .05 && last !== 5) {
            hide.stop();
            shown = last = 5;
        } else if (charge <= .15 && !last) {
            shown = last = 15;
            hide.restart();
        }
    }
    onDischargingChanged: Qt.callLater(check)
    onChargeChanged: Qt.callLater(check)
    Component.onCompleted: Qt.callLater(check)
    readonly property Timer hide: Timer { interval: 10000; onTriggered: root.shown = 0 }
}
