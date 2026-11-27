import QtQuick
import ".."

// A patch sewn on the hood band, in her jacket's look (2026-11-27): charcoal fabric,
// ink edge and hard shadow, the red hood lining running just inside, and a cream
// stitch. Text on it should be cream (`fg`). `tone` changes the fabric (warnings).
Item {
    id: root
    default property alias content: inner.data
    property color tone: Theme.bg1
    readonly property color fg: Theme.cream
    property color lining: Theme.red
    property int h: 28
    property int padding: 10
    property bool clickable: false
    property bool hovered: mouse.containsMouse
    signal clicked(var button)
    signal scrolled(int delta)

    implicitHeight: h
    implicitWidth: inner.childrenRect.width + padding * 2

    Rectangle { x: Theme.shadow; y: Theme.shadow; width: parent.width; height: parent.height; radius: 9; color: Theme.ink }
    Rectangle {
        id: patch
        width: parent.width; height: parent.height
        radius: 9
        y: root.clickable && root.hovered ? -1 : 0
        color: root.clickable && root.hovered ? Qt.lighter(root.tone, 1.25) : root.tone
        border.color: Theme.ink; border.width: Theme.stroke
        // red lining
        Rectangle { anchors.fill: parent; anchors.margins: 2.5; radius: 7; color: "transparent"
                    border.color: root.lining; border.width: 1.4; opacity: 0.9 }
        // cream stitch along the top edge, like the seams on her jacket
        Row {
            x: 9; y: 4.5; spacing: 3
            Repeater { model: Math.max(0, Math.floor((root.width - 18) / 7))
                       Rectangle { width: 4; height: 1.2; radius: 0.6; color: Theme.cream; opacity: 0.28 } }
        }
    }
    Item {
        id: inner
        y: patch.y
        x: root.padding
        width: parent.width - root.padding * 2; height: parent.height
    }
    MouseArea {
        id: mouse
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: e => root.clicked(e.button)
        onWheel: w => root.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }
}
