import QtQuick
import ".."

// The bar's body: Gigi's hood, as in her real design. Pointed cat ears with
// the red lining, an eyelet in the middle for her ahoge (Ahoge.qml, drawn in front), the black
// X tape + yellow patch + little fang tag on the fabric between the ears, and
// the hood's edge at the bottom: a silver zipper with the jagged orange teeth
// hanging under it. Two silver eyelets let the drawstrings (clock tag) out.
Item {
    id: root
    property int earH: 32
    property int bandH: 38
    property int hem: 17              // zipper (5) + jagged teeth
    property int earDx: 100           // ears' distance from the centre
    property int cordGap: 64
    property color tone: Theme.orange
    readonly property int bandTop: earH
    readonly property int bandBottom: earH + bandH + hem
    readonly property real cx: (width - Theme.shadow) / 2
    // eyelet the ahoge comes out of
    readonly property real ahogeX: cx - 6
    readonly property real ahogeY: bandTop + 9

    implicitHeight: bandBottom + Theme.shadow

    Canvas {
        id: cv
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target: root; function onToneChanged() { cv.requestPaint() } }

        function rr(c, x, y, w, h, r) {
            c.beginPath()
            c.moveTo(x + r, y); c.lineTo(x + w - r, y); c.arcTo(x + w, y, x + w, y + r, r)
            c.lineTo(x + w, y + h - r); c.arcTo(x + w, y + h, x + w - r, y + h, r)
            c.lineTo(x + r, y + h); c.arcTo(x, y + h, x, y + h - r, r)
            c.lineTo(x, y + r); c.arcTo(x, y, x + r, y, r); c.closePath()
        }
        // pointed cat ear, tip leaning outwards
        function ear(c, ex, side, dx, dy, inset) {
            const t = root.bandTop + 12, i = inset || 0
            c.beginPath()
            c.moveTo(ex - 30 + i * 1.6 + dx, t + dy)
            c.quadraticCurveTo(ex - 18 + side * 8 + dx, root.bandTop * 0.45 + i + dy, ex + side * 14 + dx, 1 + i * 1.5 + dy)
            c.quadraticCurveTo(ex + 18 + side * 8 + dx, root.bandTop * 0.45 + i + dy, ex + 30 - i * 1.6 + dx, t + dy)
            c.closePath()
        }
        // the band + the hood's jagged edge as one outline
        function body(c, ox, oy) {
            const S = Theme.shadow, W = width - S, top = root.bandTop, r = 16
            const zb = top + root.bandH + 5          // bottom of the zipper strip
            // irregular teeth like the real hood edge, right → left
            const TW = [34, 24, 40, 28, 30], TD = [1, 0.7, 1.2, 0.8, 0.95], depth = root.hem - 4
            c.beginPath()
            c.moveTo(ox + r, oy + top); c.lineTo(ox + W - r, oy + top); c.arcTo(ox + W, oy + top, ox + W, oy + top + r, r)
            c.lineTo(ox + W, oy + zb)
            c.lineTo(ox + W - r, oy + zb)
            let x = W - r, k = 0
            while (x > r + 12) {
                const tw = Math.min(TW[k % TW.length], x - r)
                c.lineTo(ox + x - tw * 0.55, oy + zb + depth * TD[k % TD.length])
                c.lineTo(ox + x - tw, oy + zb)
                x -= tw; k++
            }
            c.lineTo(ox, oy + zb)
            c.lineTo(ox, oy + top + r); c.arcTo(ox, oy + top, ox + r, oy + top, r); c.closePath()
        }
        onPaint: {
            const c = getContext("2d"); c.reset()
            const S = Theme.shadow, W = width - S, top = root.bandTop, r = 16
            const ink = Theme.ink, cx = root.cx
            c.lineJoin = "round"; c.lineCap = "round"

            // ears (behind the band): shadow, orange, red lining
            for (const s of [-1, 1]) {
                const ex = cx + s * root.earDx
                ear(c, ex, s, S, S); c.fillStyle = ink; c.fill()
                ear(c, ex, s, 0, 0); c.fillStyle = root.tone; c.fill()
                c.lineWidth = Theme.stroke; c.strokeStyle = ink; c.stroke()
                ear(c, ex, s, 0, 3, 7); c.fillStyle = Theme.red; c.fill()
                c.lineWidth = 1.2; c.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.6); c.stroke()
            }

            const ax = root.ahogeX, ay = root.ahogeY   // the ahoge itself is Ahoge.qml, in front of the band

            // band + teeth: shadow, fabric
            body(c, S, S); c.fillStyle = ink; c.fill()
            body(c, 0, 0); c.fillStyle = root.tone; c.fill()

            c.save()
            body(c, 0, 0); c.clip()
            // a little shading on the teeth so they read as a fold of the hood
            const zt = top + root.bandH, zb = zt + 5
            c.fillStyle = Qt.darker(root.tone, 1.14); c.fillRect(0, zb, W, root.hem)
            // silver zipper along the edge
            c.fillStyle = Theme.bg2; c.fillRect(0, zt, W, 5)
            c.fillStyle = Theme.silver
            for (let x = 2; x < W; x += 5) c.fillRect(x, zt + (Math.round(x / 5) % 2 ? 0.5 : 1.8), 3, 2.6)
            c.strokeStyle = ink; c.lineWidth = 1.4
            c.beginPath(); c.moveTo(0, zt); c.lineTo(W, zt); c.moveTo(0, zb); c.lineTo(W, zb); c.stroke()
            c.restore()

            // top stitching
            c.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.32); c.lineWidth = 1.3
            for (let x = r; x < W - r; x += 9) { c.beginPath(); c.moveTo(x, top + 5); c.lineTo(Math.min(x + 5, W - r), top + 5); c.stroke() }

            // outline
            body(c, 0, 0); c.lineWidth = Theme.stroke; c.strokeStyle = ink; c.stroke()

            // eyelet for the ahoge
            c.beginPath(); c.arc(ax, ay, 4.5, 0, Math.PI * 2); c.fillStyle = Theme.bg1; c.fill()
            c.lineWidth = 2.2; c.strokeStyle = Theme.silver; c.stroke()
            c.lineWidth = 1; c.strokeStyle = ink; c.beginPath(); c.arc(ax, ay, 5.8, 0, Math.PI * 2); c.stroke()

            // black X tape + yellow oval patch, right of the centre (as on her hood)
            const xx = cx + 52, xy = top + root.bandH / 2 - 2
            c.beginPath(); c.ellipse(xx - 2, xy + 3, 26, 12); c.fillStyle = Theme.yellow; c.fill()
            c.lineWidth = 1.4; c.strokeStyle = ink; c.stroke()
            for (const a of [0.72, -0.72]) {
                c.save(); c.translate(xx - 6, xy - 3); c.rotate(a)
                c.fillStyle = Qt.rgba(0, 0, 0, 0.35); c.fillRect(-14 + 1.5, -3.5 + 1.5, 28, 7)
                c.fillStyle = "#1a1a1e"; c.fillRect(-14, -3.5, 28, 7)
                c.fillStyle = Qt.rgba(1, 1, 1, 0.12); c.fillRect(-14, -3.5, 28, 2)
                c.restore()
            }

            // little cream fang tag, left of the centre
            c.save(); c.translate(cx - 58, top + root.bandH / 2); c.rotate(-0.18)
            c.fillStyle = ink; c.fillRect(-10 + 2, -9 + 2, 20, 18)
            c.fillStyle = Theme.cream; c.fillRect(-10, -9, 20, 18)
            c.lineWidth = 1.4; c.strokeStyle = ink; c.strokeRect(-10, -9, 20, 18)
            c.beginPath(); c.moveTo(-6, -2); c.quadraticCurveTo(-1, 3, 4, -2); c.strokeStyle = ink; c.stroke()
            c.beginPath(); c.moveTo(-3, 0.2); c.lineTo(-1.6, 3.8); c.lineTo(-0.2, 0.9); c.closePath()
            c.fillStyle = "white"; c.fill(); c.lineWidth = 0.9; c.stroke()
            c.beginPath(); c.arc(5, -4.5, 1.6, 0, Math.PI * 2); c.fillStyle = Theme.red; c.fill()
            c.restore()

            // silver eyelets for the drawstrings, in the zipper strip
            for (const s of [-1, 1]) {
                const x = cx + s * root.cordGap / 2, y = zt + 2.5
                c.beginPath(); c.arc(x, y, 6, 0, Math.PI * 2)
                c.fillStyle = Theme.silver; c.fill(); c.lineWidth = 1.6; c.strokeStyle = ink; c.stroke()
                c.beginPath(); c.arc(x, y, 2.6, 0, Math.PI * 2); c.fillStyle = Theme.bg0; c.fill()
            }
        }
    }
}
