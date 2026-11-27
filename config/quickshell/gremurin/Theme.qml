pragma Singleton
import QtQuick
import Quickshell

// Gremurin palette, taken from Gigi's real design: charcoal jacket, hood orange,
// red hood lining / scarf, yellow patch, silver zipper, blonde+brown hair, red-pink eyes.
Singleton {
    // hair / chocolate base
    readonly property color bg0: "#121315"
    readonly property color bg1: "#1c1d21"
    readonly property color bg2: "#2a2b31"
    readonly property color hair: "#5a3a28"
    readonly property color caramel: "#e3c28c"
    // text
    readonly property color cream: "#fff4e6"
    readonly property color muted: "#a8a4a6"
    readonly property color ink: "#0d0d10"
    // accents
    readonly property color orange: "#fb9a2c"     // hoodie
    readonly property color orange2: "#ffc06a"
    readonly property color yellow: "#ffcf3f"     // band-aid
    readonly property color rose: "#ff4f6d"       // eyes (red leaning pink)
    readonly property color pink: "#ff8fab"
    readonly property color red: "#c8172f"        // hood lining, scarf
    readonly property color silver: "#c9ccd3"     // zipper
    readonly property color blonde: "#f3d9a4"     // front of her hair
    readonly property color lime: "#a8d672"

    readonly property string font: "Gluten"
    readonly property string icons: "Symbols Nerd Font"
    readonly property string mono: "ComicShannsMono Nerd Font"

    readonly property int barH: 40
    readonly property int stroke: 2
    readonly property int shadow: 3
}
