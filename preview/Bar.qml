import QtQuick
import "shell/widgets"

Window {
    id: win
    width: 1280; height: 190; visible: true; color: "#241812"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop }
    BarContent {
        id: bar
        x: 10; y: 8; width: parent.width - 20
        wsModel: [{id:1,occupied:true,active:false},{id:2,occupied:true,active:true},{id:3,occupied:false,active:false},
                  {id:4,occupied:true,active:false,urgent:true},{id:5,occupied:false,active:false}]
        title: "kitty — ~/Proyectos/gremurin"
        timeText: "18:10"; dateText: "sat 18 oct"
        volume: 0.62; battery: 0.81; charging: false
        mediaTitle: "Guren no Yumiya (cover)"; mediaPlaying: true
        netName: "grem-net"; netUp: true; notifCount: 3; btState: 2; btCount: 1; wifiState: 2; wifiSignal: 0.7; gigiState: "live"; gigiTitle: "【TRAILS IN THE SKY】tournament arc!!"
        sysItems: [{icon:"\u{f0ee0}",value:0.12,label:"12%",detail:"48°C"},{icon:"\u{f035b}",value:0.41,label:"41%",detail:"6.3G/15.4G"},{icon:"\u{f02ca}",value:0.48,label:"48%",detail:"23G libre"},{icon:"\u{f02dc}",value:0.88,label:"88%",detail:"337G libre"}]
    }
    Timer {
        interval: 600; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() })
    }
}
