import QtQuick
import ".."

// Gigi herself peeking over the hood as the launcher button (wiggles on hover).
// Cut out of fan art by scripts/cut-gigi-peek.py; set source to grem.png for the old grem.
Item {
    id: root
    property int size: Theme.barH + 4
    signal clicked(var button)
    implicitWidth: size + Theme.shadow; implicitHeight: size + Theme.shadow
    Rectangle { x: Theme.shadow; y: Theme.shadow; width: root.size; height: width; radius: width / 2; color: Theme.ink }
    Image {
        id: img
        width: root.size; height: root.size
        source: Qt.resolvedUrl("gigi-badge.png")
        fillMode: Image.PreserveAspectFit; mipmap: true
        smooth: true
        rotation: mouse.containsMouse ? -10 : 0
        scale: mouse.pressed ? 0.9 : 1
        Behavior on rotation { SpringAnimation { spring: 4; damping: 0.18 } }
        Behavior on scale { NumberAnimation { duration: 80 } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent; hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => root.clicked(e.button)
    }
}
