import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "telon"

// Changing workspace, full screen: on that screen Gigi's hood zips shut over everything in a
// flash (the «telón», telon/Telon.qml), she peeks over the zipper with the workspace's number
// and how many windows it has, and it unzips onto the new workspace. ~0.9 s, clicks go through.
Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property var hmon: Hyprland.monitorFor(modelData)
            readonly property int ws: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : 0
            property int last: ws
            property bool ready: false
            visible: t.p > 0.001
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.namespace: "gremurin-wstelon"
            WlrLayershell.layer: WlrLayer.Overlay

            Timer { interval: 1500; running: true; onTriggered: { win.ready = true; win.last = win.ws } }
            onWsChanged: {
                if (!ready || ws <= 0 || ws === last || Hub.gameOn) { if (ws > 0) last = ws; return }
                last = ws
                const w = Hyprland.workspaces.values.find(x => x.id === ws)
                const n = w ? w.toplevels.values.length : 0
                const what = n === 0 ? "vacío" : n === 1 ? "1 ventana" : n + " ventanas"
                t.cerrar(ws + " · " + what, () => Qt.callLater(() => t.abrir(undefined, null)))
            }

            Telon {
                id: t
                font: Theme.font
                closeMs: 300
                revealMs: 200
                holdMs: 180
                hideMs: 120
                openMs: 340
            }
        }
    }
}
