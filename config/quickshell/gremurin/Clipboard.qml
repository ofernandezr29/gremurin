import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Clipboard history (Super+C, ipc "clip toggle"): a card dropping from under the bar with
// everything copied lately (bin/grem-clip keeps it; wl-paste --watch feeds it from autostart).
// Pick one → it goes back on the clipboard and the card closes; then paste as usual.
Scope {
    id: root
    property var items: []
    readonly property string bin: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/gremurin/bin/grem-clip"

    function refresh() { lister.running = false; lister.running = true }
    function run(args, then) {
        const p = runner.createObject(root, { command: [root.bin].concat(args) })
        p.exited.connect(() => { if (then) then(); p.destroy() })
        p.running = true
    }
    Component { id: runner; Process {} }
    Process {
        id: lister
        command: [root.bin, "list"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.items = JSON.parse(text) } catch (e) { root.items = [] } }
        }
    }
    Connections {
        target: Hub
        function onClipOpenChanged() {
            if (Hub.clipOpen) { card.query = ""; card.selected = 0; card.now = new Date(); root.refresh(); card.focusSearch() }
        }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.clipOpen || box.opacity > 0.01
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-clip"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.clipOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: Hub.clipOpen = false }
        Item {
            id: box
            anchors.fill: parent
            opacity: Hub.clipOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 130 } }
            ClipCard {
                id: card
                x: (win.width - width) / 2
                y: 6 + 18 + 38 + 7 + 12 + (Hub.clipOpen ? 0 : -14)
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                items: root.items
                onPick: id => { root.run(["copy", id]); Hub.clipOpen = false }
                onPin: (id, on) => root.run([on ? "pin" : "unpin", id], root.refresh)
                onRemove: id => root.run(["delete", id], root.refresh)
                onClearAll: root.run(["clear"], root.refresh)
                onClose: Hub.clipOpen = false
                MouseArea { anchors.fill: parent; z: -1 }
            }
        }
    }
}
