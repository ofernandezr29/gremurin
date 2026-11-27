import QtQuick
import ".."

// Oshi TV card (OshiTV.qml feeds it from bin/grem-oshi), in the hood look: who's live now,
// who streams next (with a countdown) and the rest. Click a row to open the stream.
//   oshis: [{ name, id, state: live|upcoming|none|error, title, start, url, thumb, avatar }]
Item {
    id: root
    property var oshis: []
    property var now: new Date()
    property bool checking: false
    property real checked: 0
    property int selected: 0
    signal open(string url)
    signal refresh()
    signal edit()
    signal close()

    function untilText(t) {
        const s = t - now.getTime() / 1000
        if (s <= 60) return "ya mismo"
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.round((s % 3600) / 60)
        return "en " + (d ? d + " d " : "") + (h ? h + " h " : "") + (!d && m ? m + " min" : "")
    }
    function since(t) {
        const s = Math.max(0, now.getTime() / 1000 - t)
        return Math.floor(s / 3600) ? Math.floor(s / 3600) + " h " + Math.round((s % 3600) / 60) + " min" : Math.round(s / 60) + " min"
    }
    readonly property int liveCount: oshis.filter(o => o.state === "live").length

    implicitWidth: 500 + 6
    implicitHeight: card.height + 6
    focus: true
    Keys.onPressed: e => {
        const n = oshis.length
        if (e.key === Qt.Key_Escape) root.close()
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) selected = Math.min(n - 1, selected + 1)
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) selected = Math.max(0, selected - 1)
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && n) root.open(oshis[selected].url)
        else if (e.key === Qt.Key_R) root.refresh()
        else return
        e.accepted = true
    }

    Rectangle { x: 6; y: 6; width: card.width; height: card.height; radius: 22; color: Theme.ink }
    Rectangle {
        id: card
        width: 500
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
            // the on-air lamp, lit when someone is live
            Rectangle {
                x: parent.width - 58; y: 18; width: 26; height: 26; radius: 13
                color: root.liveCount ? "#ff2f55" : "#5c1f27"; border.color: Theme.ink; border.width: Theme.stroke
                Rectangle { x: 6; y: 5; width: 7; height: 4; radius: 2; rotation: -30; color: "white"; opacity: root.liveCount ? 0.85 : 0.2 }
                SequentialAnimation on scale { running: root.liveCount > 0; loops: Animation.Infinite
                    NumberAnimation { to: 1.12; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine } }
            }
            Column {
                x: 20; y: 14; spacing: -3
                Text { text: "oshi tv"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                Text {
                    text: root.checking ? "mirando YouTube…"
                        : (root.liveCount ? root.liveCount + " en directo · " : "nadie en directo · ")
                          + (root.checked ? "visto hace " + root.since(root.checked) : "sin mirar aún")
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                }
            }
        }

        Column {
            id: body
            x: 14; y: header.height + 26
            width: parent.width - 28
            spacing: 6
            Repeater {
                model: root.oshis
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: root.selected === index
                    readonly property bool big: modelData.state === "live" || modelData.state === "upcoming"
                    width: body.width
                    height: big ? 86 : 52
                    Rectangle {
                        anchors.fill: parent; radius: 14
                        color: row.modelData.state === "live" ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.22)
                             : row.sel ? Qt.rgba(Theme.orange.r, Theme.orange.g, Theme.orange.b, 0.14)
                             : rm.containsMouse ? Theme.bg2 : "transparent"
                        border.color: row.modelData.state === "live" ? Theme.red : row.sel ? Theme.orange : "transparent"
                        border.width: 1.5
                    }
                    // avatar in a silver pull ring
                    Rectangle {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 40; height: 40; radius: 20
                        color: Theme.silver; border.color: Theme.ink; border.width: Theme.stroke
                        Canvas {
                            id: av
                            anchors.fill: parent; anchors.margins: 4
                            property string src: row.modelData.avatar ? "file://" + row.modelData.avatar : ""
                            onSrcChanged: if (src) loadImage(src)
                            onImageLoaded: requestPaint()
                            onPaint: {
                                const c = getContext("2d"); c.reset()
                                c.beginPath(); c.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2); c.closePath()
                                c.fillStyle = Theme.bg2; c.fill()
                                if (src && isImageLoaded(src)) { c.save(); c.clip(); c.drawImage(src, 0, 0, width, height); c.restore() }
                            }
                        }
                    }
                    Column {
                        x: 62; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - (row.big ? 128 : 14)
                        spacing: 2
                        Row {
                            spacing: 8
                            Text { text: row.modelData.name; color: Theme.cream; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Black }
                            Rectangle {
                                visible: row.modelData.state !== "none"
                                anchors.verticalCenter: parent.verticalCenter
                                width: badge.implicitWidth + 14; height: 18; radius: 9
                                color: row.modelData.state === "live" ? Theme.red : row.modelData.state === "upcoming" ? Theme.orange : Theme.bg2
                                border.color: Theme.ink; border.width: 1.2
                                Text { id: badge; anchors.centerIn: parent
                                       text: row.modelData.state === "live" ? "EN DIRECTO · " + root.since(row.modelData.start)
                                           : row.modelData.state === "upcoming" ? root.untilText(row.modelData.start) : "no pude mirar"
                                       color: row.modelData.state === "live" ? Theme.cream : Theme.ink
                                       font.family: Theme.font; font.pixelSize: 10; font.weight: Font.Black }
                            }
                        }
                        Text {
                            width: parent.width
                            text: row.big ? row.modelData.title : "sin directos a la vista"
                            maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
                            color: row.big ? Theme.cream : Theme.muted
                            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                        }
                        Text {
                            visible: row.modelData.state === "upcoming"
                            text: Qt.formatDateTime(new Date(row.modelData.start * 1000), "dddd d · hh:mm").toLowerCase()
                            color: Theme.orange2; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                        }
                    }
                    // thumbnail for live / upcoming
                    Rectangle {
                        visible: row.big
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 112; height: 63; radius: 8; color: Theme.bg0
                        border.color: row.modelData.state === "live" ? Theme.red : Theme.silver; border.width: 2
                        Image { anchors.fill: parent; anchors.margins: 3; source: row.big ? row.modelData.thumb : ""
                                fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true }
                    }
                    MouseArea {
                        id: rm
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.selected = row.index
                        onClicked: root.open(row.modelData.url)
                    }
                }
            }
            Text {
                visible: root.oshis.length === 0
                width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 10; bottomPadding: 10
                text: root.checking ? "un momento…" : "aún no sé nada; pulsa «mirar ahora»"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
            }
            Rectangle { width: parent.width; height: 1.5; color: Theme.ink; opacity: 0.6 }
            Item {
                width: parent.width; height: 22
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "mirar ahora"
                    color: r1.containsMouse ? Theme.yellow : Theme.orange2
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: r1; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.refresh() }
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "elegir oshis… (armario)"
                    color: r2.containsMouse ? Theme.yellow : Theme.muted
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: r2; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.edit() }
                }
            }
        }
    }
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"; border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: 3; width: card.width - 6; height: card.height - 6; radius: 19; color: "transparent"
                border.color: Theme.red; border.width: 1.4; opacity: 0.9 }
}
