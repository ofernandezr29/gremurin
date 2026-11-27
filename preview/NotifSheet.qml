import QtQuick
import "shell/widgets"
import "shell"
Window {
    id: win; width: 900; height: 720; visible: true; color: "#121315"
    Image { anchors.fill: parent; source: "wallpapers/gigi-callejon.jpg"; fillMode: Image.PreserveAspectCrop; opacity: .5 }
    QtObject { id: root
        function imageFor(n) { return n.image || Qt.resolvedUrl("shell/widgets/gigi-head.png") }
        function actionsFor(n) { return (n.actions || []) } }
    QtObject { id: hub; property bool dnd: false; property bool centerOpen: true
        property var history: [{appName:"Discord", summary:"lapirmax", body:"oye viste el directo de gigi?? 🧡", urgency:1},
                               {appName:"", summary:"Spotify en pausa", body:"vuelve solo cuando cierres el directo de Gigi", urgency:1},
                               {appName:"Batería", summary:"Batería baja", body:"queda un 8%", urgency:2, actions:[{text:"ahorro"}]}]
        function clearAll() {} function dismiss(n) {} }
    Item { x: 20; y: 20; width: 400; height: 680
        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: hub.centerOpen = false

            Rectangle { x: 6; y: 6; width: parent.width - 6; height: parent.height - 6; radius: 20; color: Theme.ink }
            Rectangle {
                id: sheet
                width: parent.width - 6; height: parent.height - 6; radius: 20
                color: Theme.bg0
                clip: true

                // the hood band: title, Gigi's head, X tape, zipper + teeth
                Rectangle { width: parent.width; height: 74; radius: 20; color: Theme.orange }
                Rectangle { y: 30; width: parent.width; height: 44; color: Theme.orange }
                Row {
                    x: 16; y: 62; spacing: 6
                    Repeater { model: Math.max(0, Math.floor((sheet.width - 32) / 13))
                               Rectangle { width: 7; height: 1.6; radius: 1; color: Theme.ink; opacity: 0.35 } }
                }
                Image { x: parent.width - 90; y: 24; width: 76; height: 53; z: 1; source: Qt.resolvedUrl("shell/widgets/gigi-head.png")
                        fillMode: Image.PreserveAspectFit; mipmap: true }
                XTape { x: parent.width - 150; y: 16; width: 54; height: 30; rotation: -8 }
                Column {
                    x: 18; y: 6
                    spacing: 2
                    Text { text: "gremlin mail"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                    Text { text: hub.history.length === 0 ? "nothing broke. yet." : hub.history.length + " things happened"
                           color: Theme.hair; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                }
                HoodHem { y: 74; width: parent.width; height: 19; z: 2 }
                Row {
                    x: 18; y: 104; spacing: 10
                    Repeater {
                        model: [
                            { label: hub.dnd ? "do not disturb: on" : "do not disturb: off", on: hub.dnd, act: () => hub.dnd = !hub.dnd },
                            { label: "clear all", on: false, act: () => hub.clearAll() }
                        ]
                        Item {
                            required property var modelData
                            width: bt.implicitWidth + 26; height: 30
                            Rectangle { x: 3; y: 3; width: parent.width - 3; height: 27; radius: 13.5; color: Theme.ink }
                            Rectangle {
                                width: parent.width - 3; height: 27; radius: 13.5
                                y: bm.containsMouse ? -1 : 0
                                color: modelData.on ? Theme.red : bm.containsMouse ? Theme.yellow : Theme.bg2
                                border.color: bm.containsMouse || modelData.on ? Theme.ink : Theme.hair; border.width: 1.5
                                Txt { id: bt; anchors.centerIn: parent; text: modelData.label; font.pixelSize: 12
                                      color: modelData.on ? Theme.cream : bm.containsMouse ? Theme.ink : Theme.cream }
                            }
                            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: modelData.act() }
                        }
                    }
                }
                ListView {
                    x: 14; y: 150; width: parent.width - 28; height: parent.height - 164
                    spacing: 10; clip: true
                    model: hub.history
                    delegate: NotifCard {
                        required property var modelData
                        width: ListView.view.width
                        app: modelData.appName
                        summary: modelData.summary
                        body: modelData.body
                        image: root.imageFor(modelData)
                        critical: modelData.urgency === 2
                        actions: root.actionsFor(modelData)
                        onClosed: hub.dismiss(modelData)
                    }
                    Text {
                        visible: hub.history.length === 0
                        anchors.centerIn: parent
                        text: "the grems are asleep, Gigi too"
                        color: Theme.hair; font.family: Theme.font; font.pixelSize: 16
                    }
                }
            }
            // the active window's edge: orange
            Rectangle { width: sheet.width; height: sheet.height; radius: 20; color: "transparent"
                        border.color: Theme.orange; border.width: 3 }
        }
    }
    Column { x: 460; y: 30; spacing: 14
        NotifCard { width: 372; app: "Discord"; summary: "lapirmax"; body: "oye viste el directo??"; image: Qt.resolvedUrl("shell/widgets/gigi-head.png"); progress: 0.6 }
        NotifCard { width: 372; app: "batería"; summary: "Batería baja"; body: "queda un 8%"; critical: true; actions: [{text:"ahorro"},{text:"vale"}] }
    }
    Timer { interval: 900; running: true
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length-1]); Qt.quit() }) }
}
