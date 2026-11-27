import QtQuick
import ".."

// The black X tape + yellow oval patch from her hood (as drawn in Hood.qml).
Canvas {
    property bool oval: true
    width: 60; height: 34
    onPaint: {
        const c = getContext("2d"); c.reset()
        const k = Math.min(width / 60, height / 34)
        c.scale(k, k)
        if (oval) {
            c.beginPath(); c.ellipse(8, 9, 50, 24); c.fillStyle = Theme.yellow; c.fill()
            c.lineWidth = 1.4; c.strokeStyle = Theme.ink; c.stroke()
        }
        for (const a of [0.72, -0.72]) {
            c.save(); c.translate(29, 15); c.rotate(a)
            c.fillStyle = Qt.rgba(0, 0, 0, 0.35); c.fillRect(-14 + 1.5, -3.5 + 1.5, 28, 7)
            c.fillStyle = "#1a1a1e"; c.fillRect(-14, -3.5, 28, 7)
            c.fillStyle = Qt.rgba(1, 1, 1, 0.12); c.fillRect(-14, -3.5, 28, 2)
            c.restore()
        }
    }
}
