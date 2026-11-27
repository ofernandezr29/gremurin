import QtQuick
import ".."

// A band-aid shaped pill: coloured adhesive tabs with perforation dots,
// cream gauze pad in the middle that holds the content.
Item {
    id: root
    default property alias content: pad.data
    property color tone: Theme.yellow
    property color padColor: Theme.cream
    property int h: Theme.barH - 6
    property int tab: Math.round(h * 0.52)
    property int padding: 10
    property bool hovered: mouse.containsMouse
    property bool clickable: false
    property bool lifted: hovered && clickable
    signal clicked(var button)
    signal scrolled(int delta)

    implicitHeight: h + Theme.shadow
    implicitWidth: pad.childrenRect.width + padding * 2 + tab * 2 + Theme.shadow

    // hard shadow
    Rectangle {
        x: Theme.shadow; y: Theme.shadow
        width: parent.width - Theme.shadow; height: root.h
        radius: height / 2
        color: Theme.ink
    }
    Item {
        id: body
        width: parent.width - Theme.shadow; height: root.h
        y: root.lifted ? -1 : 0
        Behavior on y { NumberAnimation { duration: 90 } }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.tone
            border.color: Theme.ink
            border.width: Theme.stroke
        }
        // perforations on both tabs
        Repeater {
            model: 2
            Grid {
                required property int index
                columns: 2; spacing: 3
                anchors.verticalCenter: parent.verticalCenter
                x: index === 0 ? root.tab * 0.3 : body.width - root.tab * 0.3 - width
                Repeater {
                    model: 4
                    Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.ink; opacity: 0.28 }
                }
            }
        }
        // gauze pad
        Rectangle {
            id: padBg
            x: root.tab; y: 4
            width: body.width - root.tab * 2; height: body.height - 8
            radius: 6
            color: root.padColor
            border.color: Theme.ink
            border.width: 1.5
            Item {
                id: pad
                anchors.fill: parent
                anchors.leftMargin: root.padding; anchors.rightMargin: root.padding
            }
        }
    }
    MouseArea {
        id: mouse
        z: -1   // below the pad so widgets inside keep their own clicks
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: e => root.clicked(e.button)
        onWheel: w => root.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }
}
