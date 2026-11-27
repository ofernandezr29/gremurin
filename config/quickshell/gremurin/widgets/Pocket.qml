import QtQuick
import ".."

// A sewn-on patch for the hood band: lighter fabric, ink edge, a dashed
// stitch running just inside it. Holds a row of content.
Item {
    id: root
    default property alias content: inner.data
    property color tone: Theme.cream
    property int h: 28
    property int padding: 10
    property bool clickable: false
    property bool hovered: mouse.containsMouse
    signal clicked(var button)
    signal scrolled(int delta)

    implicitHeight: h
    implicitWidth: inner.childrenRect.width + padding * 2

    Rectangle {
        id: patch
        anchors.fill: parent
        radius: 10
        color: root.tone
        border.color: Theme.ink; border.width: Theme.stroke
        y: root.clickable && root.hovered ? -1 : 0
    }
    Canvas {
        id: stitch
        anchors.fill: parent; anchors.margins: 4
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            c.strokeStyle = Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.38)
            c.lineWidth = 1.2; c.lineCap = "round"
            const w = width, h = height, r = 7
            // dashes along a rounded rect
            const dash = 4, gap = 3
            const seg = (x1, y1, x2, y2) => {
                const len = Math.hypot(x2 - x1, y2 - y1)
                for (let t = 0; t < len; t += dash + gap) {
                    const a = t / len, b = Math.min(t + dash, len) / len
                    c.beginPath(); c.moveTo(x1 + (x2 - x1) * a, y1 + (y2 - y1) * a)
                    c.lineTo(x1 + (x2 - x1) * b, y1 + (y2 - y1) * b); c.stroke()
                }
            }
            seg(r, 0.5, w - r, 0.5); seg(r, h - 0.5, w - r, h - 0.5)
            seg(0.5, r, 0.5, h - r); seg(w - 0.5, r, w - 0.5, h - r)
        }
    }
    Item {
        id: inner
        anchors.fill: parent
        anchors.leftMargin: root.padding; anchors.rightMargin: root.padding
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
