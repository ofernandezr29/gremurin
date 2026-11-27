import QtQuick
import "shell/widgets"
Window {
    id: win
    width: 420; height: 500; visible: true; color: "#241812"
    Image { anchors.fill: parent; source: "wallpapers/gremurin-night.png"; fillMode: Image.PreserveAspectCrop }
    BluetoothCard {
        x: 24; y: 24
        scanning: true; adapterName: "archlinux"
        expanded: "JBL Sense Littrue"
        devices: [
            { name: "JBL Sense Lite", icon: "audio-headset", connected: true, paired: true, busy: false, battery: 0.8 },
            { name: "MX Master 3", icon: "input-mouse", connected: false, paired: true, busy: false, battery: -1 },
            { name: "Galaxy Buds2", icon: "audio-headphones", connected: false, paired: false, busy: true, battery: -1 },
            { name: "LAPTOP-6C0B4UMO", icon: "computer", connected: false, paired: false, busy: false, battery: -1 } ]
    }
    Timer { interval: 700; running: true
            onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() }) }
}
