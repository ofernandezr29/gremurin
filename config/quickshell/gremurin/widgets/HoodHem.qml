import QtQuick
import ".."

// The hood's edge as in the bar (Hood.qml): a silver zipper strip with the
// irregular jagged orange teeth hanging under it and the hard ink shadow.
// Put it at the bottom of an orange band; it hangs `height` px below.
Canvas {
    id: hem
    property color tone: Theme.orange
    property real zip: 5
    height: 19
    onWidthChanged: requestPaint()
    onToneChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset()
        const S = Theme.shadow, W = width, z = zip, depth = height - z - S - 1
        const TW = [34, 24, 40, 28, 30], TD = [1, 0.7, 1.2, 0.8, 0.95]
        function teeth(ox, oy) {
            c.beginPath(); c.moveTo(ox, oy + z)
            let x = 0, k = 0
            while (x < W) {
                const tw = TW[k % 5]
                c.lineTo(ox + x + tw * 0.45, oy + z + depth * TD[k % 5] / 1.2)
                c.lineTo(ox + x + tw, oy + z)
                x += tw; k++
            }
            c.closePath()
        }
        c.lineJoin = "round"
        teeth(S, S); c.fillStyle = Theme.ink; c.fill()
        teeth(0, 0); c.fillStyle = Qt.darker(tone, 1.14); c.fill()
        c.lineWidth = 1.6; c.strokeStyle = Theme.ink; c.stroke()
        c.fillStyle = Theme.bg2; c.fillRect(0, 0, W, z)
        c.fillStyle = Theme.silver
        for (let x = 2; x < W; x += 5) c.fillRect(x, (Math.round(x / 5) % 2 ? 0.5 : 1.8), 3, 2.6)
        c.strokeStyle = Theme.ink; c.lineWidth = 1.4
        c.beginPath(); c.moveTo(0, 0); c.lineTo(W, 0); c.moveTo(0, z); c.lineTo(W, z); c.stroke()
    }
}
