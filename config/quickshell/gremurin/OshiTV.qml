import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Oshi TV (Super+O, ipc "oshi toggle"): your hololive oshis' live / upcoming streams,
// checked every 5 min by bin/grem-oshi (every minute when one is about to start).
// Sends a notification when one goes live (Gigi's own comes from the bar's lamp).
Scope {
    id: root
    readonly property string bin: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/gremurin/bin/grem-oshi"
    readonly property string gigiId: "UCDHABijvPBnJm7F-KlNME3w"
    property var oshis: []
    property real checked: 0
    property var wasLive: ({})
    property bool first: true

    function check() { if (!checker.running) checker.running = true }
    Process {
        id: cached
        running: true
        command: [root.bin, "cached"]
        stdout: StdioCollector { onStreamFinished: { try { root.oshis = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: checker
        command: [root.bin, "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list
                try { list = JSON.parse(text) } catch (e) { return }
                const now = {}
                for (const o of list) {
                    now[o.id] = o.state === "live"
                    if (o.state === "live" && !root.wasLive[o.id] && !root.first && o.id !== root.gigiId)
                        Quickshell.execDetached(["notify-send", "-a", "oshi tv", "-i", o.avatar || "",
                                                 "¡" + o.name + " está en directo!", o.title || ""])
                }
                root.wasLive = now
                root.first = false
                root.oshis = list
                root.checked = Date.now() / 1000
            }
        }
    }
    readonly property bool soon: oshis.some(o => o.state === "upcoming" && o.start - Date.now() / 1000 < 900)
    Timer { interval: root.soon ? 60000 : 300000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.check() }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.oshiOpen || box.opacity > 0.01
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-oshi"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.oshiOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        MouseArea { anchors.fill: parent; onClicked: Hub.oshiOpen = false }
        Item {
            id: box
            anchors.fill: parent
            opacity: Hub.oshiOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 130 } }
            OshiCard {
                id: card
                x: (win.width - width) / 2
                y: 6 + 18 + 38 + 7 + 12 + (Hub.oshiOpen ? 0 : -14)
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                focus: Hub.oshiOpen
                oshis: root.oshis
                checked: root.checked
                checking: checker.running
                onOpen: url => { Hub.oshiOpen = false; Quickshell.execDetached(["xdg-open", url]) }
                onRefresh: root.check()
                onEdit: { Hub.oshiOpen = false; Quickshell.execDetached(["sh", "-c", "${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/bin/grem-armario oshis"]) }
                onClose: Hub.oshiOpen = false
                MouseArea { anchors.fill: parent; z: -1 }
            }
        }
    }
    Connections {
        target: Hub
        function onOshiOpenChanged() {
            if (!Hub.oshiOpen) return
            card.now = new Date(); card.selected = 0
            if (Date.now() / 1000 - root.checked > 120) root.check()
        }
    }
    IpcHandler {
        target: "oshi"
        function toggle(): void { Hub.oshiOpen = !Hub.oshiOpen }
        function check(): void { root.check() }
    }
}
