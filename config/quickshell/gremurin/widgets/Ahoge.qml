import QtQuick
import ".."

// Gigi's ahoge: one thick brown strand coming out of the eyelet on top of her
// hood, rising and curling over into a hook (like in her art). Drawn in front
// of the band; the base sits in the eyelet and the eyelet's front rim is
// painted over it. It sways now and then and boings when poked.
Item {
    id: root
    property real baseX: 0            // eyelet centre, in the parent's coords
    property real baseY: 0
    property real len: 40             // base → top of the curl
    readonly property real k: len / 40
    signal poked()

    x: baseX - 14 * k; y: baseY - len - 4 * k
    width: 44 * k; height: len + 12 * k

    function boing() { idle.stop(); boingAnim.restart() }

    transform: Rotation { id: rot; origin.x: 14 * root.k; origin.y: root.height - 8 * root.k; angle: 0 }

    // idle: a small lazy sway every few seconds
    SequentialAnimation {
        id: idle
        running: true; loops: Animation.Infinite
        PauseAnimation { duration: 4200 }
        NumberAnimation { target: rot; property: "angle"; to: 7; duration: 380; easing.type: Easing.InOutSine }
        NumberAnimation { target: rot; property: "angle"; to: -4; duration: 520; easing.type: Easing.InOutSine }
        NumberAnimation { target: rot; property: "angle"; to: 0; duration: 420; easing.type: Easing.OutSine }
    }
    // poked: a springy boing, then back to idling
    SequentialAnimation {
        id: boingAnim
        NumberAnimation { target: rot; property: "angle"; to: -18; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: rot; property: "angle"; to: 13; duration: 170; easing.type: Easing.InOutQuad }
        NumberAnimation { target: rot; property: "angle"; to: -8; duration: 170; easing.type: Easing.InOutQuad }
        NumberAnimation { target: rot; property: "angle"; to: 4; duration: 160; easing.type: Easing.InOutQuad }
        NumberAnimation { target: rot; property: "angle"; to: 0; duration: 180; easing.type: Easing.OutQuad }
        ScriptAction { script: idle.restart() }
    }

    Canvas {
        id: cv
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()

        // centreline: two cubic segments (rise, then curl over and down into the hook)
        function bez(p0, p1, p2, p3, t) {
            const u = 1 - t
            return [u*u*u*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t*t*t*p3[0],
                    u*u*u*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t*t*t*p3[1]]
        }
        function centreline() {
            const s = root.k, bx = 14 * s, by = root.height - 8 * s
            const P = (x, y) => [bx + x * s, by + y * s]
            const A = [P(0, 4), P(-5, -14), P(-6, -32), P(6, -38)]
            const B = [P(6, -38), P(17, -42), P(26, -34), P(22, -24)]
            const pts = []
            for (let i = 0; i <= 24; i++) pts.push(bez(A[0], A[1], A[2], A[3], i / 24))
            for (let i = 1; i <= 18; i++) pts.push(bez(B[0], B[1], B[2], B[3], i / 18))
            return pts
        }
        function strand(c, pts, grow) {
            // tapered ribbon: thick at the eyelet, thin at the tip of the hook
            const n = pts.length, L = [], R = []
            for (let i = 0; i < n; i++) {
                const a = pts[Math.max(0, i - 1)], b = pts[Math.min(n - 1, i + 1)]
                let dx = b[0] - a[0], dy = b[1] - a[1]; const d = Math.hypot(dx, dy) || 1
                dx /= d; dy /= d
                const t = i / (n - 1)
                const w = (5.2 * (1 - t) * (1 - t * 0.35) + 1.1) * root.k + grow
                L.push([pts[i][0] - dy * w / 2, pts[i][1] + dx * w / 2])
                R.push([pts[i][0] + dy * w / 2, pts[i][1] - dx * w / 2])
            }
            c.beginPath()
            c.moveTo(L[0][0], L[0][1])
            for (let i = 1; i < n; i++) c.lineTo(L[i][0], L[i][1])
            const tip = pts[n - 1]
            c.lineTo(tip[0], tip[1] + 0.6 * root.k)
            for (let i = n - 1; i >= 0; i--) c.lineTo(R[i][0], R[i][1])
            c.closePath()
        }
        onPaint: {
            const c = getContext("2d"); c.reset()
            c.lineJoin = "round"; c.lineCap = "round"
            const pts = centreline(), ink = Theme.ink
            // hard shadow, ink outline, hair fill
            c.save(); c.translate(2, 2); strand(c, pts, 2.4); c.fillStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.85); c.fill(); c.restore()
            strand(c, pts, 2.4); c.fillStyle = ink; c.fill()
            strand(c, pts, 0); c.fillStyle = Theme.hair; c.fill()
            // shine along the front of the strand
            c.beginPath()
            for (let i = 4; i < 30; i++) {
                const p = pts[i]
                if (i === 4) c.moveTo(p[0] - 1.2 * root.k, p[1]); else c.lineTo(p[0] - 1.2 * root.k, p[1] + 0.4)
            }
            c.strokeStyle = Qt.rgba(1, 0.85, 0.7, 0.35); c.lineWidth = 1.4 * root.k; c.stroke()
            // front rim of the eyelet over the base
            const bx = 14 * root.k, by = root.height - 8 * root.k
            c.beginPath(); c.arc(bx, by, 4.6, 0.05 * Math.PI, 0.95 * Math.PI)
            c.lineWidth = 2.4; c.strokeStyle = Theme.silver; c.stroke()
            c.beginPath(); c.arc(bx, by, 5.9, 0.05 * Math.PI, 0.95 * Math.PI)
            c.lineWidth = 1; c.strokeStyle = ink; c.stroke()
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.boing(); root.poked() }
    }
}
