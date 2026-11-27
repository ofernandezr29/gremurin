import QtQuick
import ".."

// "ooh, another screen!" — the wizard sheet that pops up when an HDMI / DP screen
// is plugged in (Screens.qml drives it). Same look as the power sheet: charcoal
// pocket, hood band with stitch + X tape + zipper teeth, Gigi peeking over it.
//   step "pick":    mirror / extend (left · right · above) / only the new one / only the laptop
//   step "confirm": "looks ok?" with a countdown that goes back if you don't answer
Item {
    id: root
    property string step: "pick"
    property int selected: 0              // tile
    property int side: 1                  // extend: 0 left, 1 right, 2 above
    property bool remember: false
    property int countdown: 15
    property string screenName: "HDMI-A-1"
    property string screenInfo: ""
    property string current: ""           // mode in use now ("" = Hyprland's default)

    readonly property var sides: [
        { key: "left",  label: "◀ left" },
        { key: "right", label: "right ▶" },
        { key: "above", label: "▲ above" }
    ]
    readonly property var entries: [
        { key: "mirror",   label: "mirror",        hint: "same thing on both",  tone: Theme.orange2 },
        { key: "extend",   label: "extend",        hint: "more room for windows", tone: Theme.orange2 },
        { key: "only-ext", label: "only the new one", hint: "laptop panel off",  tone: Theme.rose },
        { key: "only-int", label: "only the laptop", hint: "ignore the new one", tone: Theme.silver }
    ]
    function modeOf(i) { return entries[i].key === "extend" ? sides[side].key : entries[i].key }
    readonly property string mode: modeOf(selected)

    // the card never writes its own state: the owner binds the properties and handles these
    signal pick(int index)
    signal pickSide(int index)
    signal toggleRemember()
    signal chosen(string mode)
    signal keep()
    signal undo()
    signal cancel()

    readonly property int topRoom: 136
    width: 780; height: (step === "pick" ? 360 : 268) + topRoom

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
            x: 24; y: 10
            spacing: -2
            Text { text: root.step === "pick" ? "ooh, another screen!" : "looks ok?"
                   color: Theme.ink; font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Black }
            Text {
                width: sheet.width - 150; elide: Text.ElideRight
                text: root.screenInfo !== "" ? root.screenInfo : root.screenName
                color: Theme.hair; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
            }
        }
        XTape { x: sheet.width - 96; y: 16; width: 66; height: 37; rotation: -6 }
        HoodHem { y: 78; width: parent.width; height: 20 }

        // ── step 1: pick ───────────────────────────────────────────────
        Item {
            anchors.fill: parent
            visible: root.step === "pick"

            Row {
                id: tiles
                anchors.horizontalCenter: parent.horizontalCenter
                y: 112
                spacing: 14
                Repeater {
                    model: root.entries
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        property bool on: root.selected === index
                        width: 172; height: 170
                        Rectangle { x: 4; y: 4; width: 168; height: 150; radius: 18; color: Theme.ink }
                        Rectangle {
                            width: 168; height: 150; radius: 18
                            y: tile.on ? -4 : 0
                            Behavior on y { SpringAnimation { spring: 5; damping: 0.2 } }
                            color: tile.on ? tile.modelData.tone : Theme.bg2
                            border.color: tile.on ? Theme.ink : Theme.hair; border.width: Theme.stroke
                            Rectangle { visible: tile.on; anchors.fill: parent; anchors.margins: 4; radius: 14
                                        color: "transparent"; border.color: Theme.red; border.width: 2; opacity: 0.85 }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 12
                                width: 150; height: 82; radius: 12
                                color: tile.on ? Theme.cream : Theme.bg1
                                border.color: Theme.ink; border.width: 1.5
                                ScreenDiagram {
                                    anchors.centerIn: parent; width: 140; height: 76
                                    mode: root.modeOf(tile.index); on: tile.on
                                }
                            }
                            // "now" sticker on the mode in use
                            Rectangle {
                                visible: tile.modelData.key === "extend" ? ["left", "right", "above"].includes(root.current)
                                                                         : tile.modelData.key === root.current
                                x: parent.width - width - 4; y: 4; rotation: 6; width: nowT.width + 12; height: 18; radius: 9
                                color: Theme.ink
                                Text { id: nowT; anchors.centerIn: parent; text: "now"; color: Theme.orange2
                                       font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Black }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 100; text: tile.modelData.label
                                   font.family: Theme.font; font.pixelSize: 16; font.weight: Font.Black
                                   color: tile.on ? Theme.ink : Theme.cream }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 122; text: tile.modelData.hint
                                   font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                                   color: tile.on ? Theme.hair : Theme.muted }
                        }
                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: root.pick(tile.index)
                            onClicked: { root.pick(tile.index); if (tile.modelData.key !== "extend") root.chosen(root.modeOf(tile.index)) }
                        }
                    }
                }
            }

            // extend: which side is the new screen on?
            Row {
                id: sideRow
                anchors.horizontalCenter: parent.horizontalCenter
                y: tiles.y + tiles.height + 4
                spacing: 10
                opacity: root.entries[root.selected].key === "extend" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "the new one goes"
                       color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                Repeater {
                    model: root.sides
                    Rectangle {
                        id: chip
                        required property var modelData
                        required property int index
                        property bool on: root.side === index
                        width: chipT.width + 26; height: 30; radius: 15
                        color: on ? Theme.orange2 : Theme.bg2
                        border.color: on ? Theme.ink : Theme.hair; border.width: Theme.stroke
                        Text { id: chipT; anchors.centerIn: parent; text: chip.modelData.label
                               color: chip.on ? Theme.ink : Theme.cream
                               font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Black }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.pickSide(chip.index); root.chosen(root.sides[chip.index].key) } }
                    }
                }
            }

            // remember toggle
            Row {
                x: 26; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                spacing: 8
                Rectangle {
                    width: 22; height: 22; radius: 6
                    color: root.remember ? Theme.red : Theme.bg2
                    border.color: root.remember ? Theme.ink : Theme.hair; border.width: Theme.stroke
                    Text { anchors.centerIn: parent; visible: root.remember; text: "✓"; color: Theme.ink
                           font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Black }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "don't ask again for this screen"
                       color: root.remember ? Theme.cream : Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
            }
            MouseArea { x: 20; y: parent.height - 44; width: 300; height: 36; cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleRemember() }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 16
                text: "← → choose · ↑ ↓ side · r remember · enter go · esc leave it"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 12
            }
        }

        // ── step 2: confirm ────────────────────────────────────────────
        Item {
            anchors.fill: parent
            visible: root.step === "confirm"

            ScreenDiagram {
                x: 34; y: 118; width: 240; height: 120
                mode: root.mode; on: true; maxScale: 2
            }
            Column {
                x: 300; y: 116
                spacing: 6
                Text { text: "can you see me on the new screen?"
                       color: Theme.cream; font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Black }
                Text { text: "if nothing shows up, just wait — it goes back by itself in"
                       color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                Row {
                    spacing: 12
                    topPadding: 6
                    Rectangle {
                        width: 54; height: 54; radius: 27; color: Theme.bg2
                        border.color: Theme.red; border.width: 3
                        Text { anchors.centerIn: parent; text: root.countdown; color: Theme.orange2
                               font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Black }
                    }
                    Repeater {
                        model: [ { k: "keep", label: "keep it", tone: Theme.orange, hint: "enter" },
                                 { k: "undo", label: "go back", tone: Theme.bg2, hint: "esc" } ]
                        Item {
                            id: b
                            required property var modelData
                            width: 132; height: 58
                            Rectangle { x: 4; y: 4; width: 128; height: 50; radius: 14; color: Theme.ink }
                            Rectangle {
                                width: 128; height: 50; radius: 14
                                color: b.modelData.tone
                                border.color: b.modelData.k === "keep" ? Theme.ink : Theme.hair; border.width: Theme.stroke
                                Column {
                                    anchors.centerIn: parent; spacing: 0
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: b.modelData.label
                                           color: b.modelData.k === "keep" ? Theme.ink : Theme.cream
                                           font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Black }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: b.modelData.hint
                                           color: b.modelData.k === "keep" ? Theme.hair : Theme.muted
                                           font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold }
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: b.modelData.k === "keep" ? root.keep() : root.undo() }
                        }
                    }
                }
            }
        }
    }

    // Gigi peeking over the band
    Item {
        x: 28; y: 0
        width: 280; height: root.topRoom + 6
        clip: true
        Image {
            width: 280; height: 135
            source: Qt.resolvedUrl("gigi-peek.png"); fillMode: Image.PreserveAspectFit; mipmap: true; smooth: true
            y: parent.height - height - 5
        }
    }

    Rectangle { y: root.topRoom; width: sheet.width; height: sheet.height; radius: 22; color: "transparent"
                border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: root.topRoom + 3; width: sheet.width - 6; height: sheet.height - 6; radius: 19; color: "transparent"
                border.color: Theme.ink; border.width: 1.2; opacity: 0.8 }
}
