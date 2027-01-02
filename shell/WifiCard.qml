import QtQuick
import "ui"
import "svc"

Card {
    Item {
        width: parent.width; height: 36
        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Wifi"; font.weight: Font.DemiBold }
        Toggle { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } on: Net.on; onPressed: Net.toggle() }
    }
    Fold {
        shown: Net.signIn
        Rectangle {
            width: parent.width; height: 92
            radius: Theme.r2
            color: Theme.warnBg
            Label { x: 10; y: 12; text: "This wifi wants you to sign in first"; font.weight: Font.Medium }
            Button { x: 10; y: 46; width: parent.width - 20; height: 36; strong: true; text: "Open sign-in page"; onPressed: Net.openSignIn() }
        }
        Item { width: 1; height: 6 }
    }
    Fold { shown: Net.on; WifiList {} }
}
