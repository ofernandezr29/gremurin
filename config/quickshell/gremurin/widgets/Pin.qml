import QtQuick
import ".."

// A zipper pull on the hood (like the telón's slider): silver ring, ink rim and hard
// shadow, the coloured face inside. `tone` is the face, `iconColor` the glyph.
Item {
    id: root
    property color tone: Theme.bg1
    property color hoverTone: Theme.orange2
    property string icon: ""
    property color iconColor: Theme.cream
    property color hoverIconColor: Theme.ink
    property int size: 28
    property alias hovered: mouse.containsMouse
    signal clicked(var button)
    width: size + Theme.shadow; height: size + Theme.shadow

    Rectangle { x: Theme.shadow; y: Theme.shadow; width: root.size; height: width; radius: width / 2; color: Theme.ink }
    Rectangle {
        id: ring
        width: root.size; height: width; radius: width / 2
        y: mouse.containsMouse ? -1 : 0
        rotation: mouse.containsMouse ? -8 : 0
        Behavior on rotation { SpringAnimation { spring: 5; damping: 0.2 } }
        color: Theme.silver
        border.color: Theme.ink; border.width: Theme.stroke
        // shine on the metal
        Rectangle { x: 4; y: 3; width: 7; height: 3; radius: 1.5; rotation: -35; color: "white"; opacity: 0.8 }
        Rectangle {
            id: face
            anchors.centerIn: parent
            width: parent.width - 9; height: width; radius: width / 2
            color: mouse.containsMouse ? root.hoverTone : root.tone
            border.color: Theme.ink; border.width: 1.3
            Ico {
                anchors.centerIn: parent
                text: root.icon
                color: mouse.containsMouse ? root.hoverIconColor : root.iconColor
                font.pixelSize: 13
            }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => root.clicked(e.button)
    }
}
