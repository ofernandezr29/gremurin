import QtQuick
import ".."

// The "where ya going?" power sheet, in the hood's look (2026-11-26): a charcoal
// pocket with the active window's orange edge + red lining, the hood band on top
// (stitch, X tape patch, silver zipper and jagged teeth) and Gigi peeking over it —
// she ducks behind the band for nap / bye bye.
Item {
    id: root
    property int selected: 0
    readonly property var entries: [
        { key: "lock",     icon: "\u{f033e}", label: "lock",    tone: Theme.yellow,  duck: false },
        { key: "suspend",  icon: "\u{f04b2}", label: "nap",     tone: Theme.orange2, duck: true },
        { key: "logout",   icon: "\u{f0343}", label: "log out", tone: Theme.orange,  duck: false },
        { key: "reboot",   icon: "\u{f0709}", label: "reboot",  tone: Theme.pink,    duck: false },
        { key: "shutdown", icon: "\u{f0425}", label: "bye bye", tone: Theme.red,     duck: true }
    ]
    readonly property bool ducking: entries[selected].duck
    signal chosen(string key)
    signal cancel()
    readonly property int topRoom: 136            // room above the sheet for Gigi
    width: 640; height: 304 + topRoom

    // hard ink shadow + sheet
    Rectangle { x: 7; y: root.topRoom + 7; width: parent.width - 7; height: parent.height - root.topRoom - 7; radius: 22; color: Theme.ink }
    Rectangle {
        id: sheet
        y: root.topRoom
        width: parent.width - 7; height: parent.height - root.topRoom - 7; radius: 22
        color: Theme.bg1
        clip: true

        // hood band
        Rectangle { width: parent.width; height: 78; radius: 22; color: Theme.orange }
        Rectangle { y: 30; width: parent.width; height: 48; color: Theme.orange }
        Row {
            x: 18; y: 64; spacing: 6
            Repeater { model: Math.max(0, Math.floor((sheet.width - 36) / 13))
                       Rectangle { width: 7; height: 1.6; radius: 1; color: Theme.ink; opacity: 0.35 } }
        }
        Column {
            x: 24; y: 12
            spacing: -2
            Text { text: "where ya going?"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Black }
            Text { text: "huh? but it was funny! don't get mad at me!"; color: Theme.hair
                   font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold }
        }
        XTape { x: sheet.width - 96; y: 16; width: 66; height: 37; rotation: -6 }
        HoodHem { y: 78; width: parent.width; height: 20 }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 124
            spacing: 14
            Repeater {
                model: root.entries
                Item {
                    id: btn
                    required property var modelData
                    required property int index
                    property bool on: root.selected === index
                    readonly property color fg: btn.modelData.key === "shutdown" ? Theme.cream : Theme.ink
                    width: 104; height: 140
                    Rectangle { x: 4; y: 4; width: 100; height: 120; radius: 18; color: Theme.ink }
                    Rectangle {
                        width: 100; height: 120; radius: 18
                        y: btn.on ? -4 : 0
                        Behavior on y { SpringAnimation { spring: 5; damping: 0.2 } }
                        color: btn.on ? btn.modelData.tone : Theme.bg2
                        border.color: btn.on ? Theme.ink : Theme.hair; border.width: Theme.stroke
                        // red lining inside the picked one
                        Rectangle { visible: btn.on; anchors.fill: parent; anchors.margins: 4; radius: 14
                                    color: "transparent"; border.color: btn.modelData.key === "shutdown" ? Theme.cream : Theme.red
                                    border.width: 2; opacity: 0.85 }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 18
                            width: 58; height: 50; radius: 12
                            color: btn.on ? Theme.cream : Theme.bg1
                            border.color: Theme.ink; border.width: 1.5
                            Text { anchors.centerIn: parent; text: btn.modelData.icon; font.family: Theme.icons; font.pixelSize: 28
                                   color: btn.on ? (btn.modelData.key === "shutdown" ? Theme.red : Theme.ink) : btn.modelData.tone }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 80; text: btn.modelData.label
                               font.family: Theme.font; font.pixelSize: 16; font.weight: Font.Black
                               color: btn.on ? btn.fg : Theme.cream }
                    }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selected = btn.index
                        onClicked: root.chosen(btn.modelData.key)
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
            text: "← → choose   ·   enter go   ·   esc stay"
            color: Theme.muted; font.family: Theme.font; font.pixelSize: 12
        }
    }
    // Gigi peeking over the band, her hands resting on its edge (clipped there when she ducks)
    Item {
        id: gigi
        x: 28; y: 0
        width: 280; height: root.topRoom + 6
        clip: true
        Image {
            id: peekImg
            width: 280; height: 135
            source: Qt.resolvedUrl("gigi-peek.png"); fillMode: Image.PreserveAspectFit; mipmap: true; smooth: true
            y: root.ducking ? gigi.height - 66 : gigi.height - height - 5
            Behavior on y { SpringAnimation { spring: 4; damping: 0.28 } }
        }
    }

    // the active window's edge: orange with the red lining
    Rectangle { y: root.topRoom; width: sheet.width; height: sheet.height; radius: 22; color: "transparent"
                border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: root.topRoom + 3; width: sheet.width - 6; height: sheet.height - 6; radius: 19; color: "transparent"
                border.color: Theme.ink; border.width: 1.2; opacity: 0.8 }
}
