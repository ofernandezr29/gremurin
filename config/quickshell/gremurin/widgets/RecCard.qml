import QtQuick
import ".."

// Screen recorder cards (Recorder.qml), in the hood look.
//  page "choose": what to record (zone / window / screen) and the sound, then «grabar»
//  page "done":   the result — open, folder, GIF, trim (two handles on a zipper), delete
Item {
    id: root
    property string page: "choose"
    // choose
    property int mode: 0                      // 0 zona · 1 ventana · 2 pantalla
    property int audio: 0                     // 0 sin sonido · 1 sistema · 2 micro
    readonly property var modes: [{ k: "region", label: "zona", icon: "\u{f0a6c}" },
                                  { k: "window", label: "ventana", icon: "\u{f05af}" },
                                  { k: "screen", label: "pantalla", icon: "\u{f0379}" }]
    readonly property var audios: [{ k: "none", label: "sin sonido", icon: "\u{f0581}" },
                                   { k: "system", label: "sonido del pc", icon: "\u{f057e}" },
                                   { k: "mic", label: "micro", icon: "\u{f036c}" }]
    // done
    property string file: ""
    property real duration: 0
    property real bytes: 0
    property string busy: ""                  // "gif" | "trim" while ffmpeg works
    property string note: ""
    property real from: 0
    property real to: duration
    property bool trimming: false
    onFileChanged: { from = 0; to = duration; trimming = false; note = "" }
    onDurationChanged: if (!trimming) to = duration

    signal start(string mode, string audio)
    signal cancel()
    signal act(string what)                   // open | folder | gif | delete | close
    signal trim(real from, real to)

    function fmt(s) { s = Math.max(0, s); return Math.floor(s / 60) + ":" + (s % 60).toFixed(1).padStart(4, "0") }
    function mb(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round(b / 1024)) + " KB" }

    implicitWidth: 480 + 6
    implicitHeight: card.height + 6
    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) { page === "choose" ? root.cancel() : root.act("close"); e.accepted = true; return }
        if (page !== "choose") return
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) mode = (mode + 2) % 3
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) mode = (mode + 1) % 3
        else if (e.key === Qt.Key_A || e.key === Qt.Key_Down) audio = (audio + 1) % 3
        else if (e.key === Qt.Key_Up) audio = (audio + 2) % 3
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.start(modes[mode].k, audios[audio].k)
        else return
        e.accepted = true
    }

    Rectangle { x: 6; y: 6; width: card.width; height: card.height; radius: 22; color: Theme.ink }
    Rectangle {
        id: card
        width: 480
        height: header.height + (root.page === "choose" ? choose.implicitHeight : done.implicitHeight) + 44
        radius: 22
        color: Theme.bg1
        clip: true

        Item {
            id: header
            width: parent.width; height: 64
            Rectangle { width: parent.width; height: parent.height; radius: 22; color: Theme.orange }
            Rectangle { y: 30; width: parent.width; height: parent.height - 30; color: Theme.orange }
            Row {
                x: 22; y: 7; spacing: 6
                Repeater { model: Math.max(0, Math.floor((header.width - 44) / 10))
                           Rectangle { width: 5; height: 1.4; radius: 1; color: Theme.ink; opacity: 0.35 } }
            }
            HoodHem { y: parent.height - 2; width: parent.width; height: 19; z: 2 }
            XTape { x: parent.width - 84; y: 12; width: 48; height: 27; rotation: -7 }
            Column {
                x: 20; y: 12; spacing: -3
                Text { text: root.page === "choose" ? "¿qué grabamos?" : "¡grabado!"
                       color: Theme.ink; font.family: Theme.font; font.pixelSize: 25; font.weight: Font.Black }
                Text {
                    text: root.page === "choose" ? "← → qué · ↑ ↓ sonido · enter graba · esc nada"
                        : root.file.split("/").pop() + " · " + root.fmt(root.duration) + " · " + root.mb(root.bytes)
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    width: 360; elide: Text.ElideMiddle
                }
            }
        }

        // ---------- choose ----------
        Column {
            id: choose
            visible: root.page === "choose"
            x: 18; y: header.height + 28
            width: parent.width - 36
            spacing: 14
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Repeater {
                    model: root.modes
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: root.mode === index
                        width: 132; height: 104
                        Rectangle { x: 4; y: 4; width: 128; height: 100; radius: 18; color: Theme.ink }
                        Rectangle {
                            width: 128; height: 100; radius: 18
                            y: tile.on ? -3 : 0
                            Behavior on y { SpringAnimation { spring: 5; damping: 0.2 } }
                            color: tile.on ? Theme.orange : Theme.bg2
                            border.color: tile.on ? Theme.ink : Theme.hair; border.width: Theme.stroke
                            Rectangle { visible: tile.on; anchors.fill: parent; anchors.margins: 4; radius: 14; color: "transparent"
                                        border.color: Theme.red; border.width: 2 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: tile.modelData.icon
                                   font.family: Theme.icons; font.pixelSize: 34; color: tile.on ? Theme.ink : Theme.orange2 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 66; text: tile.modelData.label
                                   font.family: Theme.font; font.pixelSize: 16; font.weight: Font.Black
                                   color: tile.on ? Theme.ink : Theme.cream }
                        }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: root.mode = tile.index
                                    onClicked: root.start(root.modes[tile.index].k, root.audios[root.audio].k) }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Repeater {
                    model: root.audios
                    Rectangle {
                        id: pill
                        required property var modelData
                        required property int index
                        readonly property bool on: root.audio === index
                        width: pl.implicitWidth + 44; height: 32; radius: 16
                        color: on ? Theme.silver : (pm.containsMouse ? Theme.bg2 : Theme.bg1)
                        border.color: on ? Theme.ink : Theme.hair; border.width: Theme.stroke
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: pill.modelData.icon; font.family: Theme.icons; font.pixelSize: 14
                                   color: pill.on ? Theme.ink : Theme.orange2; anchors.verticalCenter: parent.verticalCenter }
                            Text { id: pl; text: pill.modelData.label; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black
                                   color: pill.on ? Theme.ink : Theme.cream; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.audio = pill.index }
                    }
                }
            }
            // go: the red-pink record eye
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 190; height: 46
                Rectangle { x: 4; y: 4; width: 186; height: 42; radius: 21; color: Theme.ink }
                Rectangle {
                    width: 186; height: 42; radius: 21
                    color: gm.containsMouse ? Theme.rose : Theme.red
                    border.color: Theme.ink; border.width: Theme.stroke
                    Row {
                        anchors.centerIn: parent; spacing: 8
                        Rectangle { width: 14; height: 14; radius: 7; color: Theme.cream; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "grabar"; color: Theme.cream; font.family: Theme.font; font.pixelSize: 18; font.weight: Font.Black }
                    }
                }
                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.start(root.modes[root.mode].k, root.audios[root.audio].k) }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "para parar: super+alt+s otra vez, o el parche rojo de la barra"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
            }
        }

        // ---------- done ----------
        Column {
            id: done
            visible: root.page === "done"
            x: 18; y: header.height + 28
            width: parent.width - 36
            spacing: 12
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: [{ k: "open", label: "ver", icon: "\u{f040a}" }, { k: "folder", label: "carpeta", icon: "\u{f024b}" },
                            { k: "gif", label: "hacer gif", icon: "\u{f0d78}" }, { k: "trim", label: "recortar", icon: "\u{f0190}" },
                            { k: "delete", label: "borrar", icon: "\u{f01b4}" }]
                    Rectangle {
                        id: b
                        required property var modelData
                        readonly property bool hot: bm.containsMouse || (modelData.k === "trim" && root.trimming)
                        width: bl.implicitWidth + 46; height: 34; radius: 17
                        opacity: root.busy && (modelData.k === "gif" || modelData.k === "trim") ? 0.5 : 1
                        color: hot ? (modelData.k === "delete" ? Theme.red : Theme.orange) : Theme.bg2
                        border.color: Theme.silver; border.width: 2
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: b.modelData.icon; font.family: Theme.icons; font.pixelSize: 14
                                   color: b.hot ? Theme.ink : Theme.orange2; anchors.verticalCenter: parent.verticalCenter }
                            Text { id: bl; text: b.modelData.label; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black
                                   color: b.hot ? Theme.ink : Theme.cream; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea {
                            id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.busy && (b.modelData.k === "gif" || b.modelData.k === "trim")) return
                                if (b.modelData.k === "trim") root.trimming = !root.trimming
                                else root.act(b.modelData.k)
                            }
                        }
                    }
                }
            }
            // trim: a zipper with two silver pulls
            Item {
                id: trimBox
                visible: root.trimming
                width: parent.width; height: 74
                readonly property real span: Math.max(0.1, root.duration)
                Rectangle { id: tape; y: 22; width: parent.width; height: 14; radius: 4; color: Theme.bg2
                            border.color: Theme.ink; border.width: 1.2 }
                Rectangle { y: 18; x: tape.width * root.from / trimBox.span
                            width: tape.width * (root.to - root.from) / trimBox.span; height: 22; radius: 5
                            color: Qt.rgba(Theme.orange.r, Theme.orange.g, Theme.orange.b, 0.55)
                            border.color: Theme.red; border.width: 1.5 }
                Repeater {
                    model: 2
                    Rectangle {
                        id: handle
                        required property int index
                        readonly property real val: index === 0 ? root.from : root.to
                        x: tape.width * val / trimBox.span - width / 2; y: 12
                        width: 16; height: 34; radius: 5
                        color: Theme.silver; border.color: Theme.ink; border.width: 1.5
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 22; width: 6; height: 6; radius: 3; color: Theme.rose }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.SizeHorCursor
                            onPositionChanged: m => {
                                if (!pressed) return
                                const p = mapToItem(tape, m.x, 0).x
                                const v = Math.max(0, Math.min(trimBox.span, p / tape.width * trimBox.span))
                                if (handle.index === 0) root.from = Math.min(v, root.to - 0.2)
                                else root.to = Math.max(v, root.from + 0.2)
                            }
                        }
                    }
                }
                Text { y: 52; text: "desde " + root.fmt(root.from); color: Theme.cream; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold }
                Text { y: 52; anchors.horizontalCenter: parent.horizontalCenter; text: "queda " + root.fmt(root.to - root.from)
                       color: Theme.orange2; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Black }
                Text { y: 52; anchors.right: parent.right; text: "hasta " + root.fmt(root.to); color: Theme.cream; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold }
            }
            Item {
                visible: root.trimming
                width: parent.width; height: 34
                Rectangle {
                    anchors.right: parent.right
                    width: 150; height: 34; radius: 17
                    color: cm.containsMouse ? Theme.rose : Theme.red; border.color: Theme.ink; border.width: Theme.stroke
                    Text { anchors.centerIn: parent; text: "cortar ✂"; color: Theme.cream; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Black }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: if (!root.busy) root.trim(root.from, root.to) }
                }
            }
            Text {
                visible: text.length > 0
                width: parent.width; wrapMode: Text.Wrap
                text: root.busy === "gif" ? "haciendo el gif…" : root.busy === "trim" ? "recortando…" : root.note
                color: root.busy ? Theme.orange2 : Theme.muted; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
            }
        }
    }
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"; border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: 3; width: card.width - 6; height: card.height - 6; radius: 19; color: "transparent"
                border.color: Theme.red; border.width: 1.4; opacity: 0.9 }
}
