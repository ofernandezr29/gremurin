import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "widgets"

// Super+H: cheat sheet built from the live binds (`hyprctl binds -j`), so
// anything added in binds.lua or local.lua shows up by itself.
Scope {
    id: root
    property var groups: []      // [{ name, rows: [{ keys: [..], label }] }]

    readonly property var order: ["apps", "windows", "workspaces", "shell", "screenshots", "media", "yours"]
    readonly property var tones: ({ apps: Theme.yellow, windows: Theme.orange, workspaces: Theme.orange2,
                                    shell: Theme.pink, screenshots: Theme.yellow, media: Theme.orange2, yours: Theme.rose })

    function prettyKey(k) {
        const map = { Return: "Enter", period: ".", comma: ",", Escape: "Esc", space: "Space", Space: "Space",
                      left: "←", right: "→", up: "↑", down: "↓", Print: "Print", Tab: "Tab",
                      mouse_down: "scroll ↓", mouse_up: "scroll ↑", "mouse:272": "left drag", "mouse:273": "right drag" }
        return map[k] ?? (k.length === 1 ? k.toUpperCase() : k)
    }
    function mods(m) {
        const out = []
        if (m & 64) out.push("SUPER")
        if (m & 4) out.push("CTRL")
        if (m & 8) out.push("ALT")
        if (m & 1) out.push("SHIFT")
        return out
    }
    function parse(json) {
        let binds = []
        try { binds = JSON.parse(json) } catch (e) { return }
        const byGroup = {}
        const seen = {}
        for (const b of binds) {
            if (!b.description) continue
            let d = b.description, group = "yours", keys = null
            const m = d.match(/^([a-z ]+):\s*(.*)$/)
            if (m) { group = m[1]; d = m[2] }
            const o = d.match(/^(.*?)\s*\[(.+)\]$/)
            if (o) { d = o[1]; keys = o[2].split(" + ") }
            else keys = [...mods(b.modmask), prettyKey(b.key)]
            const id = group + "|" + d
            if (seen[id]) { seen[id].alt = true; continue }   // two binds for one action → show the first
            const row = { keys: keys, label: d }
            seen[id] = row
            ;(byGroup[group] = byGroup[group] || []).push(row)
        }
        const names = Object.keys(byGroup).sort((a, b) => {
            const ia = order.indexOf(a), ib = order.indexOf(b)
            return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib)
        })
        groups = names.map(n => ({ name: n, rows: byGroup[n] }))
    }

    Process {
        id: binds
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    Connections {
        target: Hub
        function onKeysOpenChanged() { if (Hub.keysOpen) binds.running = true }
    }

    // split groups into three balanced columns
    function columns() {
        const cols = [[], [], []], h = [0, 0, 0]
        for (const g of groups) {
            const i = h.indexOf(Math.min(...h))
            cols[i].push(g); h[i] += g.rows.length + 2
        }
        return cols
    }

    PanelWindow {
        visible: Hub.keysOpen
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-keys"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle { anchors.fill: parent; color: Theme.bg0; opacity: 0.7 }
        MouseArea { anchors.fill: parent; onClicked: Hub.keysOpen = false }

        Item {
            id: sheetBox
            anchors.centerIn: parent
            width: Math.min(parent.width - 60, 1120)
            height: Math.min(parent.height - 60, cols.implicitHeight + 150)
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_H || e.key === Qt.Key_Q) { Hub.keysOpen = false; e.accepted = true }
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
                Image { x: parent.width - 140; y: 18; width: 100; height: 70; z: 1; source: Qt.resolvedUrl("widgets/gigi-head.png")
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
    }
}
