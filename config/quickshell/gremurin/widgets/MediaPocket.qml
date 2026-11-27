import QtQuick
import ".."

// The music patch (charcoal, red lining). Resting: a little record in a silver ring (the
// album art, spinning while it plays), the title and a zipper-thread that fills as it goes.
// Hover: it opens up with ⏮ ⏯ ⏭ buttons and the artist; clicking the thread seeks.
Pocket {
    id: root
    property string title: ""
    property string artist: ""
    property string art: ""
    property string lyric: ""          // the line being sung (Spotify + letras), shown instead of the title
    property bool playing: false
    property real position: 0          // seconds
    property real length: 0            // seconds
    property bool canSeek: false
    signal action(string what)         // prev | toggle | next
    signal seek(real fraction)

    readonly property bool open: hover.hovered
    padding: 6
    clickable: true
    onClicked: b => root.action(b === Qt.RightButton ? "next" : b === Qt.MiddleButton ? "prev" : "toggle")

    HoverHandler { id: hover }

    function fmt(s) {
        s = Math.max(0, Math.floor(s))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    Row {
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter

        // the record
        Item {
            width: 20; height: 20
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                id: disc
                anchors.fill: parent; radius: 10
                color: Theme.bg0; border.color: Theme.silver; border.width: 2
                // the cover, cut round (Canvas: no shader effects needed)
                Canvas {
                    id: cover
                    anchors.fill: parent; anchors.margins: 2
                    property string src: root.art
                    property bool ready: false
                    onSrcChanged: { ready = false; if (src) loadImage(src); requestPaint() }
                    onImageLoaded: { ready = isImageLoaded(src); requestPaint() }
                    onPaint: {
                        const c = getContext("2d"); c.reset()
                        if (!ready) return
                        c.save()
                        c.beginPath(); c.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2); c.clip()
                        c.drawImage(src, 0, 0, width, height)
                        c.restore()
                    }
                }
                // grooves when there's no cover
                Rectangle { visible: !cover.ready; anchors.centerIn: parent; width: 12; height: 12; radius: 6
                            color: "transparent"; border.color: Theme.hair; border.width: 1 }
                Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: Theme.pink
                            border.color: Theme.ink; border.width: 1 }
                RotationAnimation on rotation {
                    running: root.playing; loops: Animation.Infinite
                    from: disc.rotation; to: disc.rotation + 360; duration: 4000
                }
            }
        }

        // title (+ artist when open) and the progress thread
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Txt {
                id: line
                anchors.verticalCenter: undefined
                readonly property bool sing: root.lyric.length > 0 && !root.open
                text: sing ? "\u266A " + root.lyric
                     : root.open && root.artist ? root.title + " · " + root.artist : root.title
                font.pixelSize: 12
                color: sing ? Theme.orange2 : Theme.cream
                width: Math.min(implicitWidth, root.open ? 230 : sing ? 280 : 140); elide: Text.ElideRight
                Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                // a quick fade between lines
                Behavior on text {
                    SequentialAnimation {
                        NumberAnimation { target: line; property: "opacity"; to: 0; duration: 90 }
                        PropertyAction {}
                        NumberAnimation { target: line; property: "opacity"; to: 1; duration: 160 }
                    }
                }
            }
            Item {
                id: thread
                visible: root.length > 0
                width: parent.width; height: 4
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; radius: 1
                            color: Qt.rgba(Theme.cream.r, Theme.cream.g, Theme.cream.b, 0.18) }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * Math.min(1, root.position / Math.max(1, root.length)); height: 2.5; radius: 1.2
                    color: Theme.orange
                    Behavior on width { NumberAnimation { duration: 900 } }
                }
                // a little bead (needle) at the current point
                Rectangle {
                    x: parent.width * Math.min(1, root.position / Math.max(1, root.length)) - 2.5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6; radius: 3; color: Theme.silver; border.color: Theme.ink; border.width: 1
                    Behavior on x { NumberAnimation { duration: 900 } }
                }
                MouseArea {
                    anchors.fill: parent; anchors.topMargin: -4; anchors.bottomMargin: -4
                    enabled: root.canSeek
                    cursorShape: root.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: e => root.seek(Math.max(0, Math.min(1, e.x / width)))
                }
            }
        }

        // controls, slide open on hover
        Item {
            id: ctl
            anchors.verticalCenter: parent.verticalCenter
            height: 22
            width: root.open ? ctlRow.width : 0
            clip: true
            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Row {
                id: ctlRow
                spacing: 3
                anchors.verticalCenter: parent.verticalCenter
                Txt {
                    visible: root.length > 0
                    text: root.fmt(root.position) + "/" + root.fmt(root.length)
                    font.pixelSize: 10; color: Theme.muted
                    rightPadding: 3
                }
                Repeater {
                    model: [{ a: "prev", i: "\u{f04ae}" }, { a: "toggle", i: "" }, { a: "next", i: "\u{f04ad}" }]
                    Rectangle {
                        required property var modelData
                        width: modelData.a === "toggle" ? 22 : 19; height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: m.containsMouse ? Theme.orange : (modelData.a === "toggle" ? Theme.silver : "transparent")
                        border.color: Theme.ink; border.width: modelData.a === "toggle" ? 1.5 : (m.containsMouse ? 1.5 : 0)
                        Ico {
                            anchors.centerIn: parent
                            text: modelData.a === "toggle" ? (root.playing ? "\u{f03e4}" : "\u{f040a}") : modelData.i
                            font.pixelSize: modelData.a === "toggle" ? 12 : 13
                            color: modelData.a === "toggle" || m.containsMouse ? Theme.ink : Theme.cream
                        }
                        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.action(modelData.a) }
                    }
                }
            }
        }
    }
}
