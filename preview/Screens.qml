import QtQuick
import "shell/widgets"

// preview: SCREENS_STEP=pick|confirm SCREENS_SEL=1 render.sh Screens.qml out.png
Window {
    id: win
    width: 1000; height: 600; visible: true; color: "#121315"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "#121315"; opacity: 0.72 }
    ScreensCard {
        anchors.centerIn: parent
        step: Qt.application.arguments.indexOf("confirm") >= 0 ? "confirm" : "pick"
        selected: Qt.application.arguments.indexOf("sel0") >= 0 ? 0 : 1
        side: 1; current: "right"; countdown: 12
        screenName: "HDMI-A-1"; screenInfo: "HDMI-A-1 · LG Electronics LG TV SSCR2 · 1920×1080 @ 60 Hz"
    }
    Timer {
        interval: 900; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() })
    }
}
