import QtQuick
import ".."

// Dark chocolate pill with ink outline + hard shadow (plain modules).
Item {
    id: root
    default property alias content: inner.data
    property color tone: Theme.bg1
    property color edge: Theme.ink
    property color shade: Theme.ink
    property int h: Theme.barH - 6
    property int padding: 12
    implicitHeight: h + Theme.shadow
    implicitWidth: inner.childrenRect.width + padding * 2 + Theme.shadow
    Rectangle {
        x: Theme.shadow; y: Theme.shadow
        width: parent.width - Theme.shadow; height: root.h
        radius: height / 2; color: root.shade
    }
    Rectangle {
        width: parent.width - Theme.shadow; height: root.h
        radius: height / 2; color: root.tone
        border.color: root.edge; border.width: Theme.stroke
        Item {
            id: inner
            anchors.fill: parent
            anchors.leftMargin: root.padding; anchors.rightMargin: root.padding
        }
    }
}
