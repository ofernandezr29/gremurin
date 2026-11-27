import QtQuick
import ".."

// A round enamel pin stuck on the hood: ink rim, hard shadow, a little shine.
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
        id: face
        width: root.size; height: width; radius: width / 2
        y: mouse.containsMouse ? -1 : 0
        color: mouse.containsMouse ? root.hoverTone : root.tone
        border.color: Theme.ink; border.width: Theme.stroke
        Rectangle { x: 6; y: 5; width: 6; height: 4; radius: 2; rotation: -35; color: "white"; opacity: 0.55 }
        Ico {
            anchors.centerIn: parent
            text: root.icon
            color: mouse.containsMouse ? root.hoverIconColor : root.iconColor
            font.pixelSize: 15
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => root.clicked(e.button)
    }
}
