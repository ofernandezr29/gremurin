import QtQuick
import "shell/widgets"

Window {
    id: win
    width: 900; height: 520; visible: true; color: "#121315"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "#121315"; opacity: 0.72 }
    PowerCard { anchors.centerIn: parent; selected: 0 }
    Timer {
        interval: 900; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() })
    }
}
