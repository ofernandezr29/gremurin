import QtQuick
import "shell/widgets"

Window {
    id: win
    width: 460; height: 600; visible: true; color: "#241812"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop }
    CalendarCard {
        x: 40; y: 30
        today: new Date(2026, 10, 12, 12, 40)
        hoverDate: new Date(2026, 10, 24)
        gigiState: "upcoming"; gigiTitle: "【TRAILS IN THE SKY: 1ST CHAPTER】LETS START TOURNAMENT ARC!!!!"
        gigiStart: new Date(2026, 10, 12, 23, 0).getTime() / 1000
    }
    Timer {
        interval: 700; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() })
    }
}
