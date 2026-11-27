import QtQuick
import ".."

// The desktop corkboard (Desk.qml): notes pinned on the wallpaper, under the windows, in the
// hood look — charcoal patches with the orange edge and red lining, each held by a piece of X tape.
//   info: bin/grem-corcho's JSON { pupitre: {next, clases}, kotoba: {due, word}, oshi: {...} }
Item {
    id: root
    property var info: ({})
    property var now: new Date()
    property string songTitle: ""
    property string songArtist: ""
    property string songArt: ""
    signal openPupitre()
    signal openKotoba()
    signal openUrl(string url)

    readonly property var pup: info && info.pupitre ? info.pupitre : null
    readonly property var kot: info && info.kotoba ? info.kotoba : null
    readonly property var osh: info && info.oshi ? info.oshi : null
    function hm(min) { return String(Math.floor(min / 60)).padStart(2, "0") + ":" + String(min % 60).padStart(2, "0") }
    function daysLeft(t) {
        const d0 = new Date(now); d0.setHours(0, 0, 0, 0)
        const d = Math.round((new Date(t * 1000).setHours(0, 0, 0, 0) - d0.getTime()) / 86400000)
        return d <= 0 ? "hoy" : d === 1 ? "mañana" : "en " + d + " días"
    }
    function untilText(t) {
        const s = t - now.getTime() / 1000
        if (s <= 60) return "ya mismo"
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.round((s % 3600) / 60)
        return "en " + (d ? d + " d " : "") + (h ? h + " h " : "") + (!d && m ? m + " min" : "")
    }

    width: 330
    implicitHeight: col.implicitHeight

    component Note: Item {
        id: note
        default property alias content: inner.data
        property string title: ""
        property real tilt: 0
        property bool tapeLeft: true
        signal clicked()
        width: root.width
        height: inner.childrenRect.height + 50
        rotation: tilt
        Rectangle { x: 6; y: 6; width: parent.width - 6; height: parent.height - 6; radius: 16; color: Theme.ink; opacity: 0.85 }
        Rectangle {
            width: parent.width - 6; height: parent.height - 6; radius: 16
            color: hov.hovered ? Qt.lighter(Theme.bg1, 1.2) : Theme.bg1
            border.color: Theme.orange; border.width: 3
            Rectangle { anchors.fill: parent; anchors.margins: 4; radius: 12; color: "transparent"; border.color: Theme.red; border.width: 1.3; opacity: 0.85 }
            Text { x: 16; y: 12; text: note.title; color: Theme.orange2; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black }
            Item { id: inner; x: 16; y: 34; width: parent.width - 32 }
        }
        XTape { x: note.tapeLeft ? -14 : note.width - 52; y: -12; width: 58; height: 32; oval: false; rotation: note.tapeLeft ? -28 : 26 }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: note.clicked() }
    }

    Column {
        id: col
        width: root.width
        spacing: 18

        // today: the date and today's classes
        Note {
            title: root.now.toLocaleDateString(Qt.locale("es_ES"), "dddd d 'de' MMMM").toLowerCase()
            tilt: -1.2
            onClicked: root.openPupitre()
            Column {
                width: parent.width; spacing: 4
                Repeater {
                    model: root.pup ? root.pup.clases : []
                    Row {
                        required property var modelData
                        spacing: 8
                        Rectangle { width: 6; height: 18; radius: 3; color: modelData.color; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: root.hm(modelData.inicio) + "–" + root.hm(modelData.fin); color: Theme.muted
                               font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.asignatura + (modelData.aula ? " · " + modelData.aula : ""); color: Theme.cream
                               font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                Text {
                    visible: !root.pup || root.pup.clases.length === 0
                    text: root.pup ? "hoy no hay clases 🎉" : "pupitre aún no tiene datos"
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                }
            }
        }

        // coming up: exams and deliveries
        Note {
            title: "se acerca"
            tilt: 1.0
            tapeLeft: false
            onClicked: root.openPupitre()
            Column {
                width: parent.width; spacing: 6
                Repeater {
                    model: root.pup ? root.pup.next : []
                    Item {
                        required property var modelData
                        width: parent.width; height: 34
                        Rectangle { width: 6; height: 30; radius: 3; color: modelData.color }
                        Column {
                            x: 14; width: parent.width - 100
                            Text { width: parent.width; text: (modelData.tipo === "examen" ? "examen · " : "") + modelData.titulo
                                   elide: Text.ElideRight; color: Theme.cream; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                            Text { text: modelData.asignatura; color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        Rectangle {
                            anchors.right: parent.right; y: 4
                            readonly property string when: root.daysLeft(modelData.fecha)
                            width: wt.implicitWidth + 16; height: 22; radius: 11
                            color: when === "hoy" || when === "mañana" ? Theme.red : modelData.tipo === "examen" ? Theme.orange : Theme.bg2
                            border.color: Theme.ink; border.width: 1.3
                            Text { id: wt; anchors.centerIn: parent; text: parent.when
                                   color: parent.color === Theme.bg2 ? Theme.cream : parent.color === Theme.red ? Theme.cream : Theme.ink
                                   font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Black }
                        }
                    }
                }
                Text {
                    visible: !root.pup || root.pup.next.length === 0
                    text: "nada a la vista ✓"
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                }
            }
        }

        // japanese: reviews due + word of the day (with furigana)
        Note {
            visible: !!root.kot
            title: "japonés"
            tilt: -0.8
            onClicked: root.openKotoba()
            Row {
                width: parent.width; spacing: 14
                Column {
                    spacing: -4
                    Text { visible: !!(root.kot && root.kot.word && root.kot.word.rd); text: root.kot && root.kot.word ? root.kot.word.rd : ""
                           anchors.horizontalCenter: parent.horizontalCenter
                           color: Theme.orange2; font.pixelSize: 12; font.weight: Font.Bold }
                    Text { text: root.kot && root.kot.word ? root.kot.word.jp : "—"
                           anchors.horizontalCenter: parent.horizontalCenter
                           color: Theme.cream; font.pixelSize: 34; font.weight: Font.Bold }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: root.kot && root.kot.word ? root.kot.word.es : ""; color: Theme.cream
                           font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Black }
                    Text { text: root.kot && root.kot.word ? root.kot.word.romaji : ""; color: Theme.muted
                           font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold }
                    Rectangle {
                        visible: root.kot && root.kot.due > 0
                        width: dt.implicitWidth + 16; height: 22; radius: 11
                        color: Theme.orange; border.color: Theme.ink; border.width: 1.3
                        Text { id: dt; anchors.centerIn: parent; text: (root.kot ? root.kot.due : 0) + " repasos pendientes"
                               color: Theme.ink; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Black }
                    }
                }
            }
        }

        // oshi: the next stream
        Note {
            visible: !!root.osh
            title: root.osh && root.osh.state === "live" ? "en directo ahora" : "próximo directo"
            tilt: 1.3
            tapeLeft: false
            onClicked: if (root.osh) root.openUrl(root.osh.url)
            Row {
                width: parent.width; spacing: 10
                Rectangle {
                    width: 44; height: 44; radius: 22; color: Theme.silver; border.color: Theme.ink; border.width: Theme.stroke
                    Canvas {
                        anchors.fill: parent; anchors.margins: 4
                        property string src: root.osh && root.osh.avatar ? "file://" + root.osh.avatar : ""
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
                    width: parent.width - 54; spacing: 1
                    Text { text: root.osh ? root.osh.name.replace(/ Ch\. hololive.*$/, "") : ""; color: Theme.cream
                           font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Black }
                    Text { text: root.osh ? (root.osh.state === "live" ? "¡ahora!" : root.untilText(root.osh.start)) : ""
                           color: root.osh && root.osh.state === "live" ? Theme.rose : Theme.orange2
                           font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Black }
                    Text { width: parent.width; text: root.osh ? root.osh.title : ""; elide: Text.ElideRight; maximumLineCount: 2
                           wrapMode: Text.Wrap; color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold }
                }
            }
        }

        // now playing
        Note {
            visible: root.songTitle.length > 0
            title: "suena"
            tilt: -1.0
            Row {
                width: parent.width; spacing: 10
                Rectangle {
                    width: 44; height: 44; radius: 8; color: Theme.bg0; border.color: Theme.silver; border.width: 2
                    Image { anchors.fill: parent; anchors.margins: 3; source: root.songArt; fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true }
                }
                Column {
                    width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter
                    Text { width: parent.width; text: root.songTitle; elide: Text.ElideRight; color: Theme.cream
                           font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black }
                    Text { width: parent.width; text: root.songArtist; elide: Text.ElideRight; color: Theme.muted
                           font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold }
                }
            }
        }
    }
}
