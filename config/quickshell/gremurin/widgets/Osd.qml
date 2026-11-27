import QtQuick
import ".."

// Volume / brightness pop-up: a band-aid that fills up.
Item {
    id: root
    property string icon: "\u{f057e}"
    property real value: 0.5
    property bool muted: false
    width: 300; height: 58
    Rectangle { x: 4; y: 4; width: parent.width - 4; height: parent.height - 4; radius: height / 2; color: Theme.ink }
    Rectangle {
        id: band
        width: parent.width - 4; height: parent.height - 4; radius: height / 2
        color: root.muted ? Theme.rose : Theme.yellow
        border.color: Theme.ink; border.width: Theme.stroke
        Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: root.icon; font.family: Theme.icons; font.pixelSize: 22; color: Theme.ink }
        Rectangle {
            id: track
            x: 50; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 110; height: 22; radius: 6
            color: Theme.cream; border.color: Theme.ink; border.width: 1.5
            clip: true
            Rectangle {
                x: 2; y: 2; height: parent.height - 4; radius: 4
                width: (parent.width - 4) * Math.max(0, Math.min(1, root.value))
                color: root.muted ? Theme.muted : Theme.orange
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
            // gauze dots
            Grid {
                anchors.centerIn: parent; columns: 12; spacing: 12
                Repeater { model: 12; Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.ink; opacity: 0.25 } }
            }
        }
        Text { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
               text: root.muted ? "shh" : Math.round(root.value * 100); font.family: Theme.font; font.pixelSize: 18; font.weight: Font.Black; color: Theme.ink }
    }
}
