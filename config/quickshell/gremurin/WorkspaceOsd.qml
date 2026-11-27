import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Changing workspace: on that screen a hood tag (widgets/WsTag.qml) drops from under the bar
// on its drawstrings, swinging toward where you went, shows the number for a moment and is
// pulled back up. Clicks go straight through it. Hyprland slides the workspaces underneath.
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
            visible: anim.running
            anchors.top: true
            margins.top: 60
            implicitWidth: tag.width; implicitHeight: tag.height
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.namespace: "gremurin-wstag"
            WlrLayershell.layer: WlrLayer.Top

            Timer { interval: 1500; running: true; onTriggered: { win.ready = true; win.last = win.ws } }
            onWsChanged: {
                if (!ready || ws <= 0 || ws === last) { if (ws > 0) last = ws; return }
                const dir = ws > last ? 1 : -1
                last = ws
                const w = Hyprland.workspaces.values.find(x => x.id === ws)
                tag.number = ws
                tag.count = w ? w.toplevels.values.length : 0
                let max = 5
                for (const x of Hyprland.workspaces.values) if (x.id > 0) max = Math.max(max, x.id)
                tag.total = Math.min(10, Math.max(max, ws))
                anim.dir = dir
                anim.restart()
            }

            WsTag { id: tag }

            SequentialAnimation {
                id: anim
                property int dir: 1
                ScriptAction { script: { tag.drop = 0; tag.swing = 16 * anim.dir } }
                ParallelAnimation {
                    NumberAnimation { target: tag; property: "drop"; to: 1; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                    SequentialAnimation {
                        NumberAnimation { target: tag; property: "swing"; to: -9 * anim.dir; duration: 260; easing.type: Easing.OutQuad }
                        NumberAnimation { target: tag; property: "swing"; to: 5 * anim.dir; duration: 240; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: tag; property: "swing"; to: -2 * anim.dir; duration: 200; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: tag; property: "swing"; to: 0; duration: 160; easing.type: Easing.OutQuad }
                    }
                }
                PauseAnimation { duration: 260 }
                NumberAnimation { target: tag; property: "drop"; to: 0; duration: 240; easing.type: Easing.InBack }
            }
        }
    }
}
