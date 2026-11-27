import QtQuick
import ".."

// The Bluetooth card under the bar (same hoodie header as the calendar and
// the wi-fi card). Plain data so it renders offscreen:
//   devices: [{ name, icon, connected, paired, busy, battery (-1 or 0..1), ref }]
Item {
    id: root
    property bool hasAdapter: true
    property bool on: true
    property bool scanning: false
    property string adapterName: ""
    property var devices: []
    property string failName: ""
    signal toggle(bool on)
    signal scan(bool on)
    signal activate(var ref)                 // connect / disconnect / pair, whatever fits
    signal disconnectDev(var ref)
    signal forget(var ref)
    signal openDiente()

    property string expanded: ""
    readonly property var mine: devices.filter(d => d.paired)
    readonly property var near: devices.filter(d => !d.paired)
    readonly property int connectedCount: devices.filter(d => d.connected).length

    function icon(name) {
        const map = { "audio-headset": "\u{f02cb}", "audio-headphones": "\u{f02cb}", "audio-card": "\u{f04c3}",
                      "input-mouse": "\u{f037d}", "input-keyboard": "\u{f030c}", "input-gaming": "\u{f0297}",
                      "phone": "\u{f011c}", "computer": "\u{f0322}", "input-tablet": "\u{f04f7}" }
        return map[name] ?? "\u{f00af}"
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
                Text { text: "Bluetooth"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                Text {
                    text: !root.hasAdapter ? "sin adaptador"
                        : !root.on ? "apagado"
                        : root.connectedCount === 1 ? "1 conectado"
                        : root.connectedCount > 1 ? root.connectedCount + " conectados"
                        : "encendido · " + root.adapterName
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    width: 220; elide: Text.ElideRight
                }
            }
            Item {
                visible: root.hasAdapter
                anchors.right: parent.right; anchors.rightMargin: 20; y: 22
                width: 57; height: 31
                Rectangle { x: 3; y: 3; width: 54; height: 28; radius: 14; color: Theme.ink }
                Rectangle {
                    width: 54; height: 28; radius: 14
                    color: root.on ? Theme.lime : Theme.bg2
                    border.color: Theme.ink; border.width: Theme.stroke
                    Rectangle {
                        x: root.on ? parent.width - width - 4 : 4; y: 4
                        width: 20; height: 20; radius: 10
                        color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggle(!root.on) }
            }
        }

        // one device row (used by both sections)
        Component {
            id: rowComp
            Item {
                id: rowItem
                property var d
                readonly property bool open: root.expanded === d.name + d.paired
                width: content.width
                height: 42 + (open ? 36 : 0)
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                clip: true
                Rectangle {
                    anchors.fill: parent; radius: 12
                    color: rowItem.d.connected ? Qt.rgba(Theme.orange.r, Theme.orange.g, Theme.orange.b, 0.16)
                         : rm.containsMouse || rowItem.open ? Theme.bg2 : "transparent"
                    border.color: rowItem.d.connected ? Theme.orange : "transparent"; border.width: 1.5
                }
                Row {
                    x: 10; height: 42; spacing: 10
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 22; horizontalAlignment: Text.AlignHCenter
                           text: root.icon(rowItem.d.icon); font.family: Theme.icons; font.pixelSize: 18
                           color: rowItem.d.connected ? Theme.orange2 : Theme.cream }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: rowItem.d.name; width: content.width - 120; elide: Text.ElideRight
                               color: Theme.cream; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold }
                        Text {
                            text: rowItem.d.busy ? (rowItem.d.paired ? "conectando…" : "emparejando…")
                                : root.failName === rowItem.d.name ? "no se pudo, prueba en Diente"
                                : rowItem.d.connected ? "conectado"
                                : rowItem.d.paired ? "emparejado" : "pulsa para emparejar"
                            color: root.failName === rowItem.d.name && !rowItem.d.busy ? Theme.rose
                                 : rowItem.d.connected ? Theme.orange2 : Theme.muted
                            font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                        }
                    }
                }
                // battery chip
                Rectangle {
                    visible: rowItem.d.battery >= 0
                    anchors.right: parent.right; anchors.rightMargin: 10; y: 11
                    width: bat.implicitWidth + 14; height: 20; radius: 10
                    color: rowItem.d.battery <= 0.15 ? Theme.rose : Theme.cream
                    border.color: Theme.ink; border.width: 1.5
                    Text { id: bat; anchors.centerIn: parent; text: Math.round(rowItem.d.battery * 100) + "%"
                           color: Theme.ink; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Black }
                }
                MouseArea {
                    id: rm
                    width: parent.width; height: 42
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: e => {
                        if (rowItem.d.busy) return
                        if (e.button === Qt.RightButton && rowItem.d.paired)
                            root.expanded = rowItem.open ? "" : rowItem.d.name + rowItem.d.paired
                        else { root.expanded = ""; root.activate(rowItem.d.ref) }
                    }
                }
                Row {
                    x: 12; y: 44; spacing: 8
                    Repeater {
                        model: rowItem.d.connected ? [["Desconectar", "dis"], ["Olvidar", "forget"]] : [["Conectar", "con"], ["Olvidar", "forget"]]
                        Rectangle {
                            required property var modelData
                            width: bt.implicitWidth + 26; height: 28; radius: 14
                            color: ab.containsMouse ? (modelData[1] === "forget" ? Theme.pink : Theme.yellow) : Theme.bg1
                            border.color: Theme.ink; border.width: Theme.stroke
                            Text { id: bt; anchors.centerIn: parent; text: modelData[0]; color: ab.containsMouse ? Theme.ink : Theme.cream
                                   font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Black }
                            MouseArea { id: ab; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.expanded = ""
                                                     if (modelData[1] === "dis") root.disconnectDev(rowItem.d.ref)
                                                     else if (modelData[1] === "con") root.activate(rowItem.d.ref)
                                                     else root.forget(rowItem.d.ref) } }
                        }
                    }
                }
            }
        }

        Column {
            id: content
            x: 14; y: header.height + 12
            width: parent.width - 28
            spacing: 4

            Text {
                visible: !root.on
                x: 6; text: root.hasAdapter ? "enciéndelo para ver tus dispositivos" : "no hay adaptador bluetooth"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
            }
            Text {
                visible: root.on
                x: 6; text: "mis dispositivos"
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
            }
            Text {
                visible: root.on && root.mine.length === 0
                x: 6; text: "nada emparejado todavía: pulsa «buscar»"
                color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
            }
            Repeater {
                model: root.on ? root.mine : []
                Loader { required property var modelData; sourceComponent: rowComp; onLoaded: item.d = Qt.binding(() => modelData) }
            }

            // nearby (while scanning)
            Item {
                visible: root.on
                width: parent.width; height: 26
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: root.scanning ? "cerca" : ""
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    text: root.scanning ? "parar de buscar" : "buscar dispositivos"
                    color: sc.containsMouse ? Theme.yellow : Theme.orange2
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: sc; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.scan(!root.scanning) }
                }
            }
            Flickable {
                visible: root.on && root.scanning
                width: parent.width
                height: Math.min(nearCol.implicitHeight, 200)
                contentHeight: nearCol.implicitHeight
                clip: true; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: nearCol
                    width: parent.width
                    Text {
                        visible: root.near.length === 0
                        x: 6; text: "buscando… pon el dispositivo en modo emparejamiento"
                        color: Theme.hair; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    }
                    Repeater {
                        model: root.near
                        Loader { required property var modelData; sourceComponent: rowComp; onLoaded: item.d = Qt.binding(() => modelData) }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1.5; color: Theme.ink; opacity: 0.6 }
            Item {
                width: parent.width; height: 26
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "abrir Diente (códigos, renombrar…)"
                    color: od.containsMouse ? Theme.yellow : Theme.muted
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    MouseArea { id: od; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: root.openDiente() }
                }
            }
        }
    }
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"
                border.color: Theme.ink; border.width: Theme.stroke }
}
