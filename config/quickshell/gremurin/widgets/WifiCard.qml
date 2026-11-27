import QtQuick
import ".."

// The Wi-Fi card: same hoodie header as the calendar, a list of networks
// below. Data comes in as plain JS objects so it renders offscreen too:
//   networks: [{ name, signal (0..1), secure, known, connected, busy, ref }]
// ref is whatever the caller needs back (the live WifiNetwork object).
Item {
    id: root
    property bool wifiOn: true
    property bool hasWifi: true
    property bool scanning: false
    property string wiredName: ""          // when a cable is plugged in
    property var networks: []
    property string failName: ""
    property string failText: ""
    signal toggleWifi(bool on)
    signal connectTo(var ref)
    signal connectWithPassword(var ref, string password)
    signal disconnectFrom(var ref)
    signal forget(var ref)
    signal rescan()
    signal openSettings()

    property string expanded: ""            // name of the row showing its options / password

    readonly property var current: networks.find(n => n.connected) ?? null
    function strengthIcon(s, secure) {
        const lv = s >= 0.75 ? 4 : s >= 0.5 ? 3 : s >= 0.25 ? 2 : 1
        return ["\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"][lv - 1]
    }

    implicitWidth: 360 + 6
    implicitHeight: card.height + 6

    Rectangle { x: 6; y: 6; width: card.width; height: card.height; radius: 22; color: Theme.orange
                border.color: Theme.ink; border.width: Theme.stroke }
    Rectangle {
        id: card
        width: 360
        height: header.height + content.implicitHeight + 26
        radius: 22
        color: Theme.bg1
        clip: true

        // header strip
        Item {
            id: header
            width: parent.width; height: 70
            Rectangle { width: parent.width; height: parent.height; radius: 22; color: Theme.orange }
            Rectangle { y: 30; width: parent.width; height: parent.height - 30; color: Theme.orange }
            Rectangle { y: parent.height - 7; width: parent.width; height: 7; color: Qt.darker(Theme.orange, 1.12) }
            Row {
                x: 4; y: parent.height - 7
                Repeater { model: Math.max(0, Math.ceil(header.width / 5)); Rectangle { width: 5; height: 7; color: "transparent"
                           Rectangle { x: 2; width: 1.2; height: 7; color: Theme.ink; opacity: 0.28 } } }
            }
            Rectangle { y: parent.height - 7; width: parent.width; height: 1.5; color: Theme.ink }
            Rectangle { y: parent.height; width: parent.width; height: Theme.stroke; color: Theme.ink }
            Row {
                x: 22; y: 7; spacing: 6
                Repeater { model: Math.max(0, Math.floor((header.width - 44) / 10))
                           Rectangle { width: 5; height: 1.4; radius: 1; color: Theme.ink; opacity: 0.35 } }
            }
            Column {
                x: 20; y: 16; spacing: -3
                Text { text: "Wi‑Fi"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                Text {
                    text: !root.hasWifi ? "sin tarjeta wifi"
                        : !root.wifiOn ? "apagado"
                        : root.current ? "conectada a " + root.current.name
                        : root.wiredName ? "por cable · " + root.wiredName : "sin conectar"
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    width: 220; elide: Text.ElideRight
                }
            }
            // on/off switch, sticker style
            Item {
                visible: root.hasWifi
                anchors.right: parent.right; anchors.rightMargin: 20; y: 22
                width: 54 + 3; height: 28 + 3
                Rectangle { x: 3; y: 3; width: 54; height: 28; radius: 14; color: Theme.ink }
                Rectangle {
                    width: 54; height: 28; radius: 14
                    color: root.wifiOn ? Theme.lime : Theme.bg2
                    border.color: Theme.ink; border.width: Theme.stroke
                    Rectangle {
                        x: root.wifiOn ? parent.width - width - 4 : 4; y: 4
                        width: 20; height: 20; radius: 10
                        color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleWifi(!root.wifiOn) }
            }
        }

        Column {
            id: content
            x: 14; y: header.height + 12
            width: parent.width - 28
            spacing: 4

            // section label + rescan
            Item {
                width: parent.width; height: 22
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: root.wifiOn ? "redes cerca" : "enciende el wifi para ver redes"
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                }
                Text {
                    visible: root.wifiOn
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    text: root.scanning ? "buscando…" : "actualizar"
                    color: rs.containsMouse ? Theme.yellow : Theme.orange2
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: rs; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.rescan() }
                }
            }

            Flickable {
                visible: root.wifiOn
                width: parent.width
                height: Math.min(list.implicitHeight, 330)
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: list
                    width: parent.width
                    spacing: 3
                    Repeater {
                        model: root.networks
                        Item {
                            id: rowItem
                            required property var modelData
                            readonly property bool open: root.expanded === modelData.name
                            readonly property bool needsPass: modelData.secure && !modelData.known && !modelData.connected
                            width: list.width
                            height: 42 + (open ? extra.implicitHeight + 8 : 0)
                            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            clip: true

                            Rectangle {
                                anchors.fill: parent; radius: 12
                                color: rowItem.modelData.connected ? Qt.rgba(Theme.orange.r, Theme.orange.g, Theme.orange.b, 0.16)
                                     : rm.containsMouse || rowItem.open ? Theme.bg2 : "transparent"
                                border.color: rowItem.modelData.connected ? Theme.orange : "transparent"; border.width: 1.5
                            }
                            Row {
                                x: 10; y: 0; height: 42; spacing: 10
                                Item {
                                    width: 22; height: 42
                                    Text { anchors.centerIn: parent; text: root.strengthIcon(rowItem.modelData.signal)
                                           color: rowItem.modelData.connected ? Theme.orange2 : Theme.cream
                                           font.family: Theme.icons; font.pixelSize: 18 }
                                    Text { visible: rowItem.modelData.secure; x: 14; y: 22; text: "\u{f033e}"
                                           color: Theme.muted; font.family: Theme.icons; font.pixelSize: 10 }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        text: rowItem.modelData.name
                                        width: list.width - 110; elide: Text.ElideRight
                                        color: Theme.cream; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                                    }
                                    Text {
                                        visible: text.length > 0
                                        text: rowItem.modelData.busy ? "conectando…"
                                            : root.failName === rowItem.modelData.name ? root.failText
                                            : rowItem.modelData.connected ? "conectada"
                                            : rowItem.modelData.known ? "guardada"
                                            : rowItem.modelData.secure ? "" : "abierta"
                                        color: root.failName === rowItem.modelData.name && !rowItem.modelData.busy ? Theme.rose
                                             : rowItem.modelData.connected ? Theme.orange2 : Theme.muted
                                        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                                    }
                                }
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: 12; y: 12
                                text: Math.round(rowItem.modelData.signal * 100) + "%"
                                color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                            }
                            MouseArea {
                                id: rm
                                x: 0; y: 0; width: parent.width; height: 42
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                // left: connect (or open the password / options); right: options of a saved network
                                onClicked: e => {
                                    const n = rowItem.modelData
                                    if (n.busy) return
                                    if (e.button === Qt.RightButton || n.connected || rowItem.needsPass)
                                        root.expanded = rowItem.open ? "" : n.name
                                    else { root.expanded = ""; root.connectTo(n.ref) }
                                }
                            }

                            // options / password
                            Column {
                                id: extra
                                x: 12; y: 46
                                width: parent.width - 24
                                spacing: 6
                                // password
                                Row {
                                    visible: rowItem.needsPass
                                    spacing: 8
                                    Rectangle {
                                        width: extra.width - 104; height: 30; radius: 10
                                        color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                                        TextInput {
                                            id: pass
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: show.checked ? TextInput.Normal : TextInput.Password
                                            color: Theme.ink; font.family: Theme.font; font.pixelSize: 13
                                            focus: rowItem.open && rowItem.needsPass
                                            clip: true
                                            onAccepted: if (text.length >= 8) root.connectWithPassword(rowItem.modelData.ref, text)
                                            Text { visible: !pass.text; anchors.verticalCenter: parent.verticalCenter; text: "contraseña"
                                                   color: Theme.caramel; font: pass.font }
                                        }
                                        Text {
                                            id: show
                                            property bool checked: false
                                            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                            text: checked ? "\u{f0209}" : "\u{f0208}"
                                            color: Theme.hair; font.family: Theme.icons; font.pixelSize: 14
                                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                                        onClicked: show.checked = !show.checked }
                                        }
                                    }
                                    Rectangle {
                                        width: 96; height: 30; radius: 15
                                        color: pass.text.length >= 8 ? (cb.containsMouse ? Theme.orange : Theme.yellow) : Theme.bg2
                                        border.color: Theme.ink; border.width: Theme.stroke
                                        Text { anchors.centerIn: parent; text: "Conectar"; color: Theme.ink
                                               font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black }
                                        MouseArea { id: cb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: if (pass.text.length >= 8) root.connectWithPassword(rowItem.modelData.ref, pass.text) }
                                    }
                                }
                                // connected / saved: actions
                                Row {
                                    visible: !rowItem.needsPass
                                    spacing: 8
                                    Repeater {
                                        model: rowItem.modelData.connected ? [["Desconectar", "dis"], ["Olvidar", "forget"]]
                                                                           : [["Conectar", "con"], ["Olvidar", "forget"]]
                                        Rectangle {
                                            required property var modelData
                                            width: bt.implicitWidth + 26; height: 28; radius: 14
                                            color: ab.containsMouse ? (modelData[1] === "forget" ? Theme.pink : Theme.yellow) : Theme.bg1
                                            border.color: Theme.ink; border.width: Theme.stroke
                                            Text { id: bt; anchors.centerIn: parent; text: modelData[0]
                                                   color: ab.containsMouse ? Theme.ink : Theme.cream
                                                   font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Black }
                                            MouseArea {
                                                id: ab; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.expanded = ""
                                                    if (modelData[1] === "dis") root.disconnectFrom(rowItem.modelData.ref)
                                                    else if (modelData[1] === "con") root.connectTo(rowItem.modelData.ref)
                                                    else root.forget(rowItem.modelData.ref)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // footer
            Rectangle { width: parent.width; height: 1.5; color: Theme.ink; opacity: 0.6 }
            Item {
                width: parent.width; height: 26
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "más ajustes de red…"
                    color: ms.containsMouse ? Theme.yellow : Theme.muted
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: ms; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.openSettings() }
                }
            }
        }
    }
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"
                border.color: Theme.ink; border.width: Theme.stroke }
}
