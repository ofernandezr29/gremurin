import QtQuick
import "shell/widgets"
Window {
    id: win
    width: 420; height: 560; visible: true; color: "#241812"
    Image { anchors.fill: parent; source: "wallpapers/gremurin-night.png"; fillMode: Image.PreserveAspectCrop }
    WifiCard {
        x: 24; y: 24
        networks: [
            { name: "grem-net", signal: 0.82, secure: true, known: true, connected: true, busy: false },
            { name: "MOVISTAR_8A1F", signal: 0.64, secure: true, known: false, connected: false, busy: false },
            { name: "unav-eduroam", signal: 0.51, secure: true, known: true, connected: false, busy: false },
            { name: "Cafetería libre", signal: 0.33, secure: false, known: false, connected: false, busy: false },
            { name: "DIRECT-printer", signal: 0.12, secure: true, known: false, connected: false, busy: true } ]
        expanded: "MOVISTAR_8A1F"
        failName: "unav-eduroam"; failText: "contraseña incorrecta"
    }
    Timer { interval: 700; running: true
            onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() }) }
}
