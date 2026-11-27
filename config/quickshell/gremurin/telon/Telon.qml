import QtQuick

// gremurin «telón»: Gigi's hood zipping shut over the screen / unzipping open.
// Self-contained (no Theme import) so the SDDM greeter can use the same file.
// Pictures come from scripts/make-telon.py, drawn for a 1200 px tall screen.
//
//   telon.cerrar("bye bye!", () => …)   zip it shut, Gigi pops up, then the callback
//   telon.abrir("gi murin!", () => …)   start shut, Gigi says hi, unzip, then the callback
//   telon.shut("…") / telon.clear()     jump to a state without animating
Item {
    id: t
    anchors.fill: parent
    property real p: 0            // 0 open … 1 zipped shut
    property real reveal: 0       // Gigi + caption + stickers on the shut hood
    property string caption: ""
    property string font: "Gluten"
    property int closeMs: 950
    property int openMs: 1050
    property int holdMs: 650
    property int revealMs: 420         // Gigi popping up once it is shut
    property int hideMs: 260           // and ducking before it opens
    readonly property bool busy: anim.running
    visible: p > 0.001

    readonly property real s: height / 1200
    readonly property real wedge: 900 * s
    readonly property real lead: 60 * s
    readonly property real ov: 40 * s
    readonly property real seam: height / 2
    // slider x: off the left edge when open, past the right edge (with the wedge's lead) when shut
    readonly property real pull: -wedge + p * (width + wedge + lead)

    // eat clicks while it covers the screen
    MouseArea { anchors.fill: parent; enabled: t.p > 0.2; hoverEnabled: true; preventStealing: true }

    // ---- the two halves: zipped part (clipped static strip) + the opening (moves with the slider)
    Item {
        clip: true
        width: Math.max(0, Math.min(t.width, t.pull)); height: t.seam + t.ov
        Image { source: "top-flat.png"; width: 4000 * t.s; height: parent.height; smooth: true }
    }
    Item {
        clip: true; y: t.seam - t.ov
        width: Math.max(0, Math.min(t.width, t.pull)); height: t.seam + t.ov
        Image { source: "bot-flat.png"; width: 4000 * t.s; height: parent.height; smooth: true }
    }
    Image { source: "bot-wedge.png"; x: t.pull - t.lead; y: t.seam - t.ov
            width: 1000 * t.s; height: t.seam + t.ov; smooth: true }
    Image { source: "top-wedge.png"; x: t.pull - t.lead
            width: 1000 * t.s; height: t.seam + t.ov; smooth: true }
    Image {
        source: "slider.png"; smooth: true; mipmap: true
        visible: t.p < 0.995
        width: 150 * t.s; height: 230 * t.s
        x: t.pull - 75 * t.s; y: t.seam - 40 * t.s
        transformOrigin: Item.Top
        rotation: anim.running ? Math.sin(t.p * 18) * 7 : 0     // the pull swings as it runs
    }

    // ---- what sits on the shut hood
    Item {
        anchors.fill: parent
        opacity: Math.min(1, t.reveal * 1.6)
        visible: t.reveal > 0
        Image { source: "xtape.png"; x: t.width * 0.08; y: t.seam * 0.22; width: 240 * t.s; height: 160 * t.s
                rotation: -8 + (1 - t.reveal) * 30; smooth: true }
        Image { source: "fang.png"; x: t.width * 0.86; y: t.seam + t.seam * 0.52; width: 150 * t.s; height: 150 * t.s
                rotation: 6 - (1 - t.reveal) * 30; smooth: true }
        // Gigi peeking up over the seam, hands on the zipper (clipped there, she rises from behind it)
        Item {
            x: (t.width - width) / 2; y: 0
            width: 640 * t.s; height: t.seam + 14 * t.s
            clip: true
            Image {
                source: "gigi-peek.png"; smooth: true; mipmap: true
                width: parent.width; height: width * 697 / 1460
                y: parent.height - height * t.reveal
            }
        }
        // caption under the seam
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            y: t.seam + 70 * t.s
            scale: 0.6 + 0.4 * t.reveal
            width: cap.implicitWidth; height: cap.implicitHeight
            Text { x: 7 * t.s; y: 8 * t.s; text: t.caption; font: cap.font; color: "#0d0d10" }
            Text { id: cap; text: t.caption; color: "#fff4e6"
                   style: Text.Outline; styleColor: "#0d0d10"
                   font.family: t.font; font.pixelSize: Math.round(84 * t.s); font.weight: Font.Black }
        }
    }

    // ---- animations
    property var _done: null
    function _finish() { const f = _done; _done = null; if (f) f() }
    function shut(text) { anim.stop(); caption = text || ""; p = 1; reveal = 1 }
    function clear() { anim.stop(); p = 0; reveal = 0 }
    function cerrar(text, done) {
        anim.stop(); caption = text || ""; _done = done || null
        if (p < 0.001) reveal = 0
        anim.mode = 0; anim.restart()
    }
    function abrir(text, done) {
        anim.stop(); _done = done || null
        if (text !== undefined) caption = text
        if (p < 0.001) { p = 1; reveal = 1 }   // from scratch: start shut; mid-way: open from there
        anim.mode = 1; anim.restart()
    }

    SequentialAnimation {
        id: anim
        property int mode: 0
        SequentialAnimation {
            // closing
            NumberAnimation { target: t; property: "p"; to: anim.mode === 0 ? 1 : t.p
                              duration: anim.mode === 0 ? t.closeMs * (1 - t.p) : 0; easing.type: Easing.InOutCubic }
            NumberAnimation { target: t; property: "reveal"; to: anim.mode === 0 ? 1 : t.reveal
                              duration: anim.mode === 0 ? t.revealMs : 0; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }
        PauseAnimation { duration: t.holdMs }
        SequentialAnimation {
            // opening
            NumberAnimation { target: t; property: "reveal"; to: anim.mode === 1 ? 0 : t.reveal
                              duration: anim.mode === 1 ? t.hideMs : 0; easing.type: Easing.InBack }
            NumberAnimation { target: t; property: "p"; to: anim.mode === 1 ? 0 : t.p
                              duration: anim.mode === 1 ? t.openMs : 0; easing.type: Easing.InOutCubic }
        }
        ScriptAction { script: t._finish() }
    }
}
