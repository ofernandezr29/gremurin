import QtQuick
import ".."

// Tiny picture of what a screen mode does: the laptop panel (16:10, with a base)
// and the new screen (16:9). Lit screens are hood orange; off ones are dark with an x.
Item {
    id: root
    property string mode: "mirror"        // mirror | right | left | above | only-ext | only-int
    property bool on: false               // tile picked → brighter
    property real maxScale: 1
    width: 150; height: 92

    readonly property bool extLit: mode !== "only-int"
    readonly property bool intLit: mode !== "only-ext"
    readonly property bool mirrored: mode === "mirror"

    // where each screen sits (centred in the tile)
    readonly property real lw: 52          // laptop
    readonly property real lh: 33
    readonly property real ew: 74          // external
    readonly property real eh: 42
    readonly property var lay: {
        const g = 8
        if (mode === "left")  return { lx: ew + g, ly: eh - lh, ex: 0, ey: 0, w: ew + g + lw, h: eh + 6 }
        if (mode === "above") return { lx: (ew - lw) / 2, ly: eh + g, ex: 0, ey: 0, w: ew, h: eh + g + lh + 6 }
        // right, mirror, only-*: laptop left, new screen right
        return { lx: 0, ly: eh - lh, ex: lw + g, ey: 0, w: lw + g + ew, h: eh + 6 }
    }
    readonly property real s: Math.min(maxScale, (width - 6) / lay.w, (height - 6) / lay.h)

    component Panel: Item {
        id: pn
        property bool lit: true
        property bool laptop: false
        property string glyph: ""
        // hard ink shadow, screen, red lining when lit
        Rectangle { x: 3; y: 3; width: pn.width; height: pn.height; radius: 6; color: Theme.ink }
        Rectangle {
            anchors.fill: parent; radius: 6
            color: pn.lit ? (root.on ? Theme.orange : Qt.darker(Theme.orange, 1.25)) : Theme.bg2
            border.color: pn.lit ? Theme.ink : Theme.hair; border.width: 1.6
            Rectangle { visible: pn.lit; anchors.fill: parent; anchors.margins: 3; radius: 4; color: "transparent"
                        border.color: Theme.red; border.width: 1.4; opacity: 0.8 }
            Text {
                anchors.centerIn: parent
                text: pn.lit ? pn.glyph : "×"
                color: pn.lit ? Theme.ink : Theme.muted
                font.family: Theme.font; font.pixelSize: pn.lit ? 15 : 20; font.weight: Font.Black
            }
        }
        // laptop base
        Rectangle { visible: pn.laptop; x: -5; y: pn.height + 1; width: pn.width + 10; height: 5; radius: 2.5
                    color: pn.lit ? Theme.silver : Theme.hair; border.color: Theme.ink; border.width: 1 }
    }


    Item {
        width: root.lay.w; height: root.lay.h
        anchors.centerIn: parent
        scale: root.s

        Panel {
            x: root.lay.lx; y: root.lay.ly; width: root.lw; height: root.lh
            laptop: true; lit: root.intLit
            glyph: root.mirrored ? "ω" : "1"
        }
        Panel {
            x: root.lay.ex; y: root.lay.ey; width: root.ew; height: root.eh
            lit: root.extLit
            glyph: root.mirrored ? "ω" : "2"
            // little stand
            Rectangle { x: parent.width / 2 - 3; y: parent.height + 1; width: 6; height: 4; color: Theme.hair; z: -1 }
        }
    }
}
