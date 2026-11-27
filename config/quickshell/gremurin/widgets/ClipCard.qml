import QtQuick
import ".."

// The clipboard history card (Clipboard.qml feeds it from bin/grem-clip), in the hood look:
// charcoal sheet, orange edge + red lining, hood band with the zipper on top, a cream search
// pill, one row per copy (text or a picture), pinned ones first with a silver pin.
// Data only, so it renders offscreen too:
//   items: [{ id, kind: "text"|"image", preview, chars, lines, path, bytes, time, pinned }]
Item {
    id: root
    property var items: []
    property var now: new Date()
    property alias query: search.text
    property int selected: 0
    signal pick(string id)
    signal pin(string id, bool on)
    signal remove(string id)
    signal clearAll()
    signal close()

    readonly property var shown: {
        const q = query.trim().toLowerCase()
        return q ? items.filter(i => i.kind === "text" ? (i.preview || "").toLowerCase().includes(q) : "imagen".includes(q)) : items
    }
    onShownChanged: selected = Math.max(0, Math.min(selected, shown.length - 1))
    function ago(t) {
        const s = Math.max(0, now.getTime() / 1000 - t)
        if (s < 60) return "ahora mismo"
        if (s < 3600) return "hace " + Math.floor(s / 60) + " min"
        if (s < 86400) return "hace " + Math.floor(s / 3600) + " h"
        return "hace " + Math.floor(s / 86400) + " d"
    }
    function kb(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round(b / 1024)) + " KB" }
    function focusSearch() { search.forceActiveFocus() }
    function current() { return shown[selected] }

    implicitWidth: 460 + 6
    implicitHeight: card.height + 6

    Rectangle { x: 6; y: 6; width: card.width; height: card.height; radius: 22; color: Theme.ink }
    Rectangle {
        id: card
        width: 460
        height: header.height + body.implicitHeight + 40
        radius: 22
        color: Theme.bg1
        clip: true

        Item {
            id: header
            width: parent.width; height: 70
            Rectangle { width: parent.width; height: parent.height; radius: 22; color: Theme.orange }
            Rectangle { y: 30; width: parent.width; height: parent.height - 30; color: Theme.orange }
            Row {
                x: 22; y: 7; spacing: 6
                Repeater { model: Math.max(0, Math.floor((header.width - 44) / 10))
                           Rectangle { width: 5; height: 1.4; radius: 1; color: Theme.ink; opacity: 0.35 } }
            }
            HoodHem { y: parent.height - 2; width: parent.width; height: 19; z: 2 }
            XTape { x: parent.width - 74; y: 8; width: 48; height: 27; rotation: 8 }
            Column {
                x: 20; y: 14; spacing: -3
                Text { text: "portapapeles"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                Text {
                    text: root.items.length ? root.items.length + " guardadas · enter copia · ctrl+p fija"
                                            : "copia algo y aparecerá aquí"
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                }
            }
        }

        Column {
            id: body
            x: 14; y: header.height + 26
            width: parent.width - 28
            spacing: 8

            // search pill
            Item {
                width: parent.width; height: 36
                Rectangle { x: 3; y: 3; width: parent.width - 3; height: 33; radius: 17; color: Theme.ink }
                Rectangle {
                    width: parent.width - 3; height: 33; radius: 17
                    color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0349}"; font.family: Theme.icons
                           font.pixelSize: 15; color: Theme.hair }
                    TextInput {
                        id: search
                        x: 38; width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.ink; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                        clip: true; focus: true
                        Text { visible: !search.text; text: "busca en lo copiado…"; color: Theme.caramel; font: search.font }
                        Keys.onPressed: e => {
                            const n = root.shown.length
                            if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true }
                            else if (e.key === Qt.Key_Down) { root.selected = Math.min(n - 1, root.selected + 1); e.accepted = true }
                            else if (e.key === Qt.Key_Up) { root.selected = Math.max(0, root.selected - 1); e.accepted = true }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (n) root.pick(root.current().id); e.accepted = true }
                            else if (e.key === Qt.Key_Delete && n && !search.text) { root.remove(root.current().id); e.accepted = true }
                            else if (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier) && n) {
                                root.pin(root.current().id, !root.current().pinned); e.accepted = true }
                        }
                    }
                }
            }

            Flickable {
                id: flick
                width: parent.width
                height: Math.min(list.implicitHeight, 420)
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: list
                    width: parent.width
                    spacing: 4
                    Repeater {
                        model: root.shown
                        Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool sel: root.selected === index
                            width: list.width
                            height: modelData.kind === "image" ? 74 : 54
                            onSelChanged: if (sel) {
                                if (y < flick.contentY) flick.contentY = y
                                else if (y + height > flick.contentY + flick.height) flick.contentY = y + height - flick.height
                            }
                            Rectangle {
                                anchors.fill: parent; radius: 12
                                color: row.sel ? Qt.rgba(Theme.orange.r, Theme.orange.g, Theme.orange.b, 0.18)
                                     : rm.containsMouse ? Theme.bg2 : "transparent"
                                border.color: row.sel ? Theme.red : "transparent"; border.width: 1.5
                            }
                            // picture / text
                            Rectangle {
                                visible: row.modelData.kind === "image"
                                x: 10; anchors.verticalCenter: parent.verticalCenter
                                width: 96; height: 58; radius: 8; color: Theme.bg0
                                border.color: Theme.silver; border.width: 1.5
                                Image {
                                    id: thumb
                                    anchors.fill: parent; anchors.margins: 3
                                    source: row.modelData.kind === "image" ? "file://" + row.modelData.path : ""
                                    fillMode: Image.PreserveAspectFit; asynchronous: true
                                    sourceSize.width: 200; mipmap: true
                                }
                            }
                            Column {
                                x: row.modelData.kind === "image" ? 118 : 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - 76
                                spacing: 1
                                Text {
                                    width: parent.width
                                    text: row.modelData.kind === "image" ? "imagen"
                                         : (row.modelData.preview || "").replace(/\s+/g, " ").trim()
                                    maximumLineCount: row.modelData.kind === "image" ? 1 : 2
                                    wrapMode: Text.Wrap; elide: Text.ElideRight
                                    color: Theme.cream; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                                }
                                Text {
                                    text: (row.modelData.kind === "image" ? root.kb(row.modelData.bytes || 0)
                                          : row.modelData.lines > 1 ? row.modelData.lines + " líneas" : row.modelData.chars + " letras")
                                          + " · " + root.ago(row.modelData.time)
                                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                                }
                            }
                            MouseArea {
                                id: rm
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onEntered: root.selected = row.index
                                onClicked: root.pick(row.modelData.id)
                            }
                            // pin + delete (pin always shows when pinned)
                            Row {
                                anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Repeater {
                                    model: [{ k: "pin", i: "\u{f0403}" }, { k: "del", i: "\u{f01b4}" }]
                                    Rectangle {
                                        required property var modelData
                                        visible: row.sel || rm.containsMouse || bm.containsMouse || (modelData.k === "pin" && row.modelData.pinned)
                                        width: 28; height: 28; radius: 14
                                        color: bm.containsMouse ? (modelData.k === "del" ? Theme.red : Theme.orange)
                                             : modelData.k === "pin" && row.modelData.pinned ? Theme.orange : Theme.bg2
                                        border.color: Theme.silver; border.width: 2
                                        Text { anchors.centerIn: parent; text: modelData.i; font.family: Theme.icons; font.pixelSize: 14
                                               color: bm.containsMouse || (modelData.k === "pin" && row.modelData.pinned) ? Theme.ink : Theme.cream }
                                        MouseArea {
                                            id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: modelData.k === "pin" ? root.pin(row.modelData.id, !row.modelData.pinned)
                                                                             : root.remove(row.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                visible: root.shown.length === 0
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                topPadding: 10; bottomPadding: 10
                text: root.items.length ? "nada coincide con «" + root.query + "»" : "aún no has copiado nada, gremlin"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
            }
            Rectangle { width: parent.width; height: 1.5; color: Theme.ink; opacity: 0.6 }
            Item {
                width: parent.width; height: 22
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "borrar todo (menos lo fijado)"
                    color: cm.containsMouse ? Theme.rose : Theme.muted
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: cm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.clearAll() }
                }
            }
        }
    }
    // the active window's edge: orange with the red lining
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"; border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: 3; width: card.width - 6; height: card.height - 6; radius: 19; color: "transparent"
                border.color: Theme.red; border.width: 1.4; opacity: 0.9 }
}
