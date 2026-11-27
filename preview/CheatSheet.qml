import QtQuick
import "shell/widgets"
import "shell"
Window {
    id: win; width: 1180; height: 640; visible: true; color: "#121315"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop; opacity: .5 }
    QtObject { id: hub; property bool keysOpen: true }
    QtObject { id: root
        readonly property var tones: ({ apps: Theme.yellow, windows: Theme.orange, workspaces: Theme.orange2, shell: Theme.pink })
        function columns() { const g = n => ({ name: n, rows: [{keys:["SUPER","T"],label:"terminal"},{keys:["SUPER","E"],label:"baúl"},{keys:["SUPER","SHIFT","Q"],label:"close window"}] })
            return [[g("apps"), g("shell")], [g("windows")], [g("workspaces")]] } }
        Item {
            id: sheetBox
            anchors.centerIn: parent
            width: Math.min(parent.width - 60, 1120)
            height: Math.min(parent.height - 60, cols.implicitHeight + 150)
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_H || e.key === Qt.Key_Q) { hub.keysOpen = false; e.accepted = true }
            }
            MouseArea { anchors.fill: parent }   // clicks on the sheet don't close it

            Rectangle { x: 8; y: 8; width: parent.width - 8; height: parent.height - 8; radius: 24; color: Theme.ink }
            Rectangle {
                id: sheetBg
                width: parent.width - 8; height: parent.height - 8; radius: 24
                color: Theme.bg1
                clip: true

                // the hood band: title, X tape, Gigi's head tucked behind the zipper
                Rectangle { width: parent.width; height: 84; radius: 24; color: Theme.orange }
                Rectangle { y: 30; width: parent.width; height: 54; color: Theme.orange }
                Row {
                    x: 22; y: 70; spacing: 7
                    Repeater { model: Math.max(0, Math.floor((sheetBg.width - 44) / 15))
                               Rectangle { width: 8; height: 1.8; radius: 1; color: Theme.ink; opacity: 0.35 } }
                }
                Image { x: parent.width - 140; y: 18; width: 100; height: 70; z: 1; source: Qt.resolvedUrl("shell/widgets/gigi-head.png")
                        fillMode: Image.PreserveAspectFit; mipmap: true }
                XTape { x: parent.width - 230; y: 20; width: 70; height: 40; rotation: -8 }
                Column {
                    x: 28; y: 8
                    spacing: 4
                    Text { text: "gremlin cheat sheet"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Black }
                    Text { text: "every shortcut, straight from hyprland  ·  esc or super+h to close"
                           color: Theme.hair; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                }
                HoodHem { y: 84; width: parent.width; height: 20; z: 2 }

                Flickable {
                    x: 24; y: 118; width: parent.width - 48; height: parent.height - 134
                    contentHeight: cols.implicitHeight; clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Row {
                        id: cols
                        spacing: 22
                        Repeater {
                            model: root.columns()
                            Column {
                                required property var modelData
                                width: (cols.parent.width - 44) / 3
                                spacing: 16
                                Repeater {
                                    model: modelData
                                    Column {
                                        required property var modelData
                                        width: parent.width
                                        spacing: 7
                                        // group header: a hang tag with a silver eyelet
                                        Item {
                                            height: 26; width: gh.implicitWidth + 40
                                            Rectangle { x: 3; y: 3; width: parent.width - 3; height: 23; radius: 7; color: Theme.ink }
                                            Rectangle {
                                                width: parent.width - 3; height: 23; radius: 7
                                                color: root.tones[modelData.name] ?? Theme.yellow
                                                border.color: Theme.ink; border.width: 2
                                                Rectangle { x: 7; y: 6; width: 11; height: 11; radius: 5.5; color: Theme.silver
                                                            border.color: Theme.ink; border.width: 1.3
                                                            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Theme.bg0 } }
                                                Text { id: gh; x: 25; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: Theme.ink
                                                       font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black }
                                            }
                                        }
                                        Repeater {
                                            model: modelData.rows
                                            Item {
                                                required property var modelData
                                                width: parent.width; height: 26
                                                Row {
                                                    id: chips
                                                    spacing: 4
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    Repeater {
                                                        model: modelData.keys
                                                        Item {
                                                            required property var modelData
                                                            width: kt.implicitWidth + 14; height: 22
                                                            Rectangle { x: 2; y: 2; width: parent.width; height: parent.height; radius: 6; color: Theme.ink }
                                                            Rectangle {
                                                                width: parent.width; height: parent.height; radius: 6
                                                                color: modelData === "SUPER" ? Theme.orange : Theme.cream
                                                                border.color: Theme.ink; border.width: 1.5
                                                                Text { id: kt; anchors.centerIn: parent; text: modelData
                                                                       color: Theme.ink; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Black }
                                                            }
                                                        }
                                                    }
                                                }
                                                Text {
                                                    anchors.left: chips.right; anchors.leftMargin: 10
                                                    anchors.right: parent.right
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: modelData.label; color: Theme.cream; elide: Text.ElideRight
                                                    font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            // the active window's edge: orange with the red lining
            Rectangle { width: sheetBg.width; height: sheetBg.height; radius: 24; color: "transparent"
                        border.color: Theme.orange; border.width: 3 }
            Rectangle { x: 3; y: 104; width: sheetBg.width - 6; height: sheetBg.height - 107; radius: 21; color: "transparent"
                        border.color: Theme.red; border.width: 2; opacity: 0.85 }
        }
    Timer { interval: 900; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() }) }
}
