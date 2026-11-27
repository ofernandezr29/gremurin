import QtQuick
import ".."

// Volume / brightness pop-up (2026-11-27): a charcoal patch with the red lining; the
// level is a zipper — zipped (silver teeth between orange fabric) up to the value,
// open (dim teeth) after it, the slider sitting on the level. The icon is a silver pull.
Item {
    id: root
    property string icon: "\u{f057e}"
    property real value: 0.5
    property bool muted: false
    readonly property real v: Math.max(0, Math.min(1, value))
    width: 300; height: 58

    Rectangle { x: 4; y: 4; width: parent.width - 4; height: parent.height - 4; radius: height / 2; color: Theme.ink }
    Rectangle {
        id: band
        width: parent.width - 4; height: parent.height - 4; radius: height / 2
        color: Theme.bg1
        border.color: Theme.orange; border.width: 3
        Rectangle { anchors.fill: parent; anchors.margins: 3.5; radius: height / 2; color: "transparent"
                    border.color: Theme.red; border.width: 1.4; opacity: 0.9 }

        // the pull with the icon
        Rectangle {
            x: 8; anchors.verticalCenter: parent.verticalCenter
            width: 38; height: 38; radius: 19
            color: Theme.silver; border.color: Theme.ink; border.width: Theme.stroke
            Rectangle { x: 6; y: 4; width: 9; height: 3.5; radius: 1.7; rotation: -35; color: "white"; opacity: 0.8 }
            Rectangle {
                anchors.centerIn: parent; width: 28; height: 28; radius: 14
                color: root.muted ? Theme.red : Theme.bg2; border.color: Theme.ink; border.width: 1.3
                Text { anchors.centerIn: parent; text: root.icon; font.family: Theme.icons; font.pixelSize: 16; color: Theme.cream }
            }
        }

        // the zipper
        Item {
            id: zip
            x: 56; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 112; height: 26
            readonly property real at: width * root.v
            // orange fabric on both sides of the zipped part
            Rectangle { y: 0; width: zip.at; height: 7; radius: 3; color: root.muted ? Theme.muted : Theme.orange
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } } }
            Rectangle { y: zip.height - 7; width: zip.at; height: 7; radius: 3; color: root.muted ? Theme.muted : Qt.darker(Theme.orange, 1.12)
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } } }
            // tape
            Rectangle { y: 7; width: parent.width; height: 12; radius: 3; color: Theme.bg2; border.color: Theme.ink; border.width: 1.2 }
            Row {
                x: 2; y: 9
                Repeater {
                    model: Math.max(0, Math.floor((zip.width - 4) / 7))
                    Rectangle {
                        id: tooth
                        required property int index
                        readonly property bool closed: (index + 0.5) * 7 < zip.at
                        width: 7; height: 8; color: "transparent"
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: tooth.closed ? (tooth.index % 2 ? 0 : 1) : (tooth.index % 2 ? -2 : 3)
                            width: 4.5; height: 6; radius: 1
                            color: tooth.closed ? Theme.silver : Theme.hair
                            Behavior on y { NumberAnimation { duration: 120 } }
                        }
                    }
                }
            }
            // slider
            Rectangle {
                x: Math.max(0, Math.min(zip.width - width, zip.at - width / 2)); y: 4
                width: 14; height: 18; radius: 4
                color: Theme.silver; border.color: Theme.ink; border.width: 1.5
                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: 5; height: 5; radius: 2.5; color: Theme.rose }
            }
        }
        Text { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
               text: root.muted ? "shh" : Math.round(root.v * 100)
               font.family: Theme.font; font.pixelSize: 18; font.weight: Font.Black; color: root.muted ? Theme.rose : Theme.cream }
    }
}
