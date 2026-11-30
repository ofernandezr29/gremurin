import QtQuick
import Quickshell
import Quickshell.Wayland
import "widgets"

// Pop-ups (top right, under the bar) + the "gremlin mail" history sheet.
Scope {
    id: root

    // a themed icon name the icon theme doesn't have (notify-send -i battery) used to
    // reach the Image as image://icon/<name> and draw the missing-texture square;
    // resolve names here and fall back to gigi's head when nothing matches
    function iconOrEmpty(i) {
        if (!i) return ""
        if (i.startsWith("/")) return "file://" + i
        if (i.startsWith("file:") || i.startsWith("http")) return i
        if (i.startsWith("image://icon/")) i = decodeURIComponent(i.slice(13).split("?")[0])
        else if (i.startsWith("image://")) return i
        return Quickshell.iconPath(i, true)
    }
    function imageFor(n) {
        return iconOrEmpty(n.image) || iconOrEmpty(n.appIcon || "") || Qt.resolvedUrl("widgets/gigi-head.png")
    }
    function actionsFor(n) {
        return (n.actions || []).map(a => ({ text: a.text, invoke: () => a.invoke() }))
    }

    // ---------- pop-ups ----------
    PanelWindow {
        visible: Hub.popups.length > 0 && !Hub.centerOpen
        anchors { top: true; right: true }
        margins { top: Theme.barH + 14; right: 12 }
        implicitWidth: 380
        implicitHeight: Math.max(1, stack.implicitHeight + 8)
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "gremurin-notifs"
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: stack
            width: parent.width
            spacing: 10
            Repeater {
                model: Hub.popups
                NotifCard {
                    id: card
                    required property var modelData
                    width: 372
                    app: modelData.appName
                    summary: modelData.summary
                    body: modelData.body
                    image: root.imageFor(modelData)
                    critical: modelData.urgency === 2
                    actions: root.actionsFor(modelData)
                    progress: critical ? -1 : life
                    property real life: 1
                    NumberAnimation on life {
                        running: !card.critical && !hover.hovered
                        from: card.life; to: 0
                        duration: (modelData.expireTimeout > 0 ? modelData.expireTimeout : 6500) * card.life
                        onFinished: if (card.life <= 0.001) Hub.hidePopup(card.modelData)
                    }
                    HoverHandler { id: hover }
                    onClosed: Hub.dismiss(modelData)
                    onActivated: {
                        const def = (modelData.actions || []).find(a => a.identifier === "default")
                        if (def) def.invoke()
                        Hub.hidePopup(modelData)
                    }
                }
            }
        }
    }

    // ---------- history sheet ----------
    PanelWindow {
        id: center
        visible: Hub.centerOpen
        anchors { top: true; right: true; bottom: true }
        margins { top: Theme.barH + 14; right: 12; bottom: 12 }
        implicitWidth: 400
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "gremurin-center"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Hub.centerOpen = false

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
                Image { x: parent.width - 90; y: 24; width: 76; height: 53; z: 1; source: Qt.resolvedUrl("widgets/gigi-head.png")
                        fillMode: Image.PreserveAspectFit; mipmap: true }
                XTape { x: parent.width - 150; y: 16; width: 54; height: 30; rotation: -8 }
                Column {
                    x: 18; y: 6
                    spacing: 2
                    Text { text: "gremlin mail"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black }
                    Text { text: Hub.history.length === 0 ? "nothing broke. yet." : Hub.history.length + " things happened"
                           color: Theme.hair; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                }
                HoodHem { y: 74; width: parent.width; height: 19; z: 2 }
                Row {
                    x: 18; y: 104; spacing: 10
                    Repeater {
                        model: [
                            { label: Hub.dnd ? "do not disturb: on" : "do not disturb: off", on: Hub.dnd, act: () => Hub.dnd = !Hub.dnd },
                            { label: "clear all", on: false, act: () => Hub.clearAll() }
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
                    model: Hub.history
                    delegate: NotifCard {
                        required property var modelData
                        width: ListView.view.width
                        app: modelData.appName
                        summary: modelData.summary
                        body: modelData.body
                        image: root.imageFor(modelData)
                        critical: modelData.urgency === 2
                        actions: root.actionsFor(modelData)
                        onClosed: Hub.dismiss(modelData)
                    }
                    Text {
                        visible: Hub.history.length === 0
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
}
