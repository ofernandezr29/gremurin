import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "widgets"

// The desktop corkboard (widgets/DeskBoard.qml): today's classes, the next exams / deliveries
// (Pupitre), Kotoba's reviews + word of the day, the next oshi stream and what's playing,
// pinned on the wallpaper of the first screen, under the windows. Data: bin/grem-corcho, every 5 min.
// The same data feeds the bar's clock tag (Hub.corcho). ~/.config/gremurin/corcho.off hides the board.
Scope {
    id: root
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    property bool off: false
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null

    function refresh() { if (!reader.running) reader.running = true }
    Process {
        id: reader
        command: [root.cfg + "/gremurin/bin/grem-corcho"]
        stdout: StdioCollector { onStreamFinished: { try { Hub.corcho = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        running: true
        command: ["sh", "-c", "[ -e \"" + root.cfg + "/gremurin/corcho.off\" ] && echo off || echo on"]
        stdout: SplitParser { onRead: l => root.off = l === "off" }
    }
    Timer { interval: 300000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Connections { target: Hub; function onCorchoRefresh() { root.refresh() } }

    PanelWindow {
        screen: Quickshell.screens[0]
        visible: !root.off && !Hub.gameOn
        anchors { top: true; right: true }
        margins { top: 22; right: 30 }
        implicitWidth: board.width + 20; implicitHeight: board.implicitHeight + 30
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "gremurin-corcho"
        WlrLayershell.layer: WlrLayer.Bottom
        DeskBoard {
            id: board
            x: 10; y: 14
            info: Hub.corcho
            songTitle: root.player ? (root.player.trackTitle || "") : ""
            songArtist: root.player ? (root.player.trackArtist || "") : ""
            songArt: root.player ? (root.player.trackArtUrl || "") : ""
            Timer { interval: 30000; running: true; repeat: true; onTriggered: board.now = new Date() }
            onOpenPupitre: Quickshell.execDetached(["sh", "-c", "$HOME/Proyectos/pupitre/pupitre.sh"])
            onOpenKotoba: Quickshell.execDetached(["sh", "-c", "$HOME/Proyectos/kotoba/kotoba.sh"])
            onOpenUrl: url => Quickshell.execDetached(["xdg-open", url])
        }
    }
}
