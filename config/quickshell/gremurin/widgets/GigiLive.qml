import QtQuick
import ".."

// Is Gigi live? A little red "on air" lamp sewn on the hood: dark and off
// most of the time, it lights up and glows while she's streaming.
// Hover shows the stream title (or the countdown to the next one) beside it.
Item {
    id: root
    property string state_: "none"     // none | upcoming | live | error
    property string title: ""
    property real start: 0              // epoch seconds
    property var now: new Date()
    signal clicked(var button)

    readonly property bool live: state_ === "live"
    readonly property bool upcoming: state_ === "upcoming"
    readonly property real secsLeft: start > 0 ? start - now.getTime() / 1000 : 0
    function shortLeft() {
        const s = Math.max(0, secsLeft)
        if (s < 3600) return Math.max(1, Math.round(s / 60)) + "m"
        if (s < 86400 * 2) return Math.round(s / 3600) + "h"
        return Math.round(s / 86400) + "d"
    }
    function longLeft() {
        const s = Math.max(0, secsLeft)
        if (s < 60) return "ya mismo"
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60)
        return "en " + (h > 0 ? h + " h " : "") + (m > 0 ? m + " min" : "")
    }
    readonly property string hoverText: live ? root.title
        : upcoming ? (secsLeft > 0 ? longLeft() : "a punto de empezar") + (root.title ? " · " + root.title : "")
        : state_ === "error" ? "no puedo mirar YouTube ahora"
        : "Gigi no está en directo"

    implicitWidth: row.width
    implicitHeight: row.height

    Row {
        id: row
        spacing: 7
        // hover patch with the title / countdown
        Pocket {
            id: patch
            anchors.verticalCenter: parent.verticalCenter
            visible: lamp.hovered || patchHover.hovered
            clickable: true
            onClicked: b => root.clicked(b)
            HoverHandler { id: patchHover }
            Txt {
                anchors.verticalCenter: parent.verticalCenter
                text: root.hoverText
                font.pixelSize: 12
                color: Theme.cream
                width: Math.min(implicitWidth, 230); elide: Text.ElideRight
            }
        }

        Item {
            id: lamp
            readonly property int size: 16
            property alias hovered: mouse.containsMouse
            anchors.verticalCenter: parent.verticalCenter
            width: size + 8; height: size + 8

            // glow while live: a soft halo and a ring that keeps pulsing out
            Rectangle {
                visible: root.live
                anchors.centerIn: bulb
                width: bulb.width + 10; height: width; radius: width / 2
                color: Theme.rose; opacity: 0.28
                SequentialAnimation on opacity {
                    running: root.live; loops: Animation.Infinite
                    NumberAnimation { to: 0.45; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.18; duration: 700; easing.type: Easing.InOutSine }
                }
            }
            Rectangle {
                visible: root.live
                anchors.centerIn: bulb
                width: bulb.width; height: width; radius: width / 2
                color: "transparent"; border.color: Theme.rose; border.width: 2
                SequentialAnimation on scale {
                    running: root.live; loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 2.0; duration: 1200; easing.type: Easing.OutQuad }
                    PauseAnimation { duration: 200 }
                }
                SequentialAnimation on opacity {
                    running: root.live; loops: Animation.Infinite
                    NumberAnimation { from: 0.9; to: 0; duration: 1200; easing.type: Easing.OutQuad }
                    PauseAnimation { duration: 200 }
                }
            }
            // hard shadow + the bulb
            Rectangle {
                x: bulb.x + 2; y: bulb.y + 2
                width: lamp.size; height: width; radius: width / 2; color: Theme.ink
            }
            Rectangle {
                id: bulb
                x: 4; y: 4
                width: lamp.size; height: width; radius: width / 2
                color: root.live ? "#ff2f55" : "#5c1f27"
                border.color: Theme.ink; border.width: Theme.stroke
                Behavior on color { ColorAnimation { duration: 300 } }
                // shine
                Rectangle {
                    x: 3.5; y: 3; width: 5; height: 3.5; radius: 2; rotation: -30
                    color: "white"; opacity: root.live ? 0.85 : (mouse.containsMouse ? 0.35 : 0.18)
                }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent; anchors.margins: -3
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => root.clicked(e.button)
            }
        }
    }
}
