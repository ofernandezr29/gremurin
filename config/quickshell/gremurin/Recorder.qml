import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Screen recorder (Super+Alt+S, ipc "rec toggle"): pick zone / window / screen and the sound,
// record with bin/grem-rec (wf-recorder), stop from the same key or the red patch on the bar,
// then a card bottom-right: watch, folder, make a GIF, trim, delete.
Scope {
    id: root
    readonly property string bin: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/gremurin/bin/grem-rec"
    property var pending: null

    function toggle() {
        if (Hub.recOn) { rec.signal(2); return }
        if (rec.running) return
        Hub.recDone = false
        Hub.recChoose = !Hub.recChoose
    }
    function begin(mode, audio) {
        Hub.recChoose = false
        root.pending = [root.bin, "run", mode, audio]
        later.restart()                // let the chooser unmap before slurp / the first frame
    }
    Timer { id: later; interval: 220; onTriggered: { rec.command = root.pending; rec.running = true } }

    Process {
        id: rec
        stdout: SplitParser {
            onRead: line => {
                let e
                try { e = JSON.parse(line) } catch (x) { return }
                if (e.event === "start") { Hub.recOn = true; Hub.recStart = e.start; Hub.recFile = e.file }
                else if (e.event === "done") {
                    Hub.recOn = false
                    post.file = e.file; post.duration = e.duration; post.bytes = e.bytes; post.busy = ""
                    Hub.recDone = true
                } else if (e.event === "cancel") {
                    Hub.recOn = false
                    if (e.error) Quickshell.execDetached(["notify-send", "-a", "grabadora", "no se pudo grabar", e.error])
                }
            }
        }
        onExited: Hub.recOn = false
    }
    Process {
        id: job
        stdout: SplitParser {
            onRead: line => {
                let e
                try { e = JSON.parse(line) } catch (x) { return }
                post.busy = ""
                if (e.event === "gif") post.note = "gif listo: " + e.file.split("/").pop() + " (" + post.mb(e.bytes) + ")"
                else if (e.event === "trim") {
                    post.trimming = false
                    post.file = e.file; post.duration = e.duration; post.bytes = e.bytes
                    post.note = "recortado; el original sigue en la carpeta"
                }
            }
        }
        onExited: (code) => { if (code !== 0 && post.busy) { post.note = "ffmpeg falló (" + code + ")"; post.busy = "" } }
    }

    // ---------- the chooser, centred on the focused screen ----------
    PanelWindow {
        id: chooserWin
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.recChoose
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-rec"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.recChoose ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        Rectangle { anchors.fill: parent; color: Theme.bg0; opacity: 0.55 }
        MouseArea { anchors.fill: parent; onClicked: Hub.recChoose = false }
        RecCard {
            id: chooser
            page: "choose"
            anchors.centerIn: parent
            focus: Hub.recChoose
            onStart: (m, a) => root.begin(m, a)
            onCancel: Hub.recChoose = false
            MouseArea { anchors.fill: parent; z: -1 }
        }
    }

    // ---------- after recording: bottom-right card ----------
    PanelWindow {
        id: postWin
        visible: Hub.recDone
        anchors { bottom: true; right: true }
        margins { bottom: 18; right: 18 }
        implicitWidth: post.implicitWidth; implicitHeight: post.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-rec-done"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.recDone ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        RecCard {
            id: post
            page: "done"
            onAct: what => {
                if (what === "open") Quickshell.execDetached(["sh", "-c", "mpv --force-window " + JSON.stringify(post.file) + " || xdg-open " + JSON.stringify(post.file)])
                else if (what === "folder") Quickshell.execDetached(["sh", "-c", "d=$(dirname " + JSON.stringify(post.file) + "); $HOME/Proyectos/baul/baul.sh \"$d\" || xdg-open \"$d\""])
                else if (what === "gif") { post.busy = "gif"; job.command = [root.bin, "gif", post.file]; job.running = true }
                else if (what === "delete") { Quickshell.execDetached(["rm", "-f", post.file]); Hub.recDone = false }
                else if (what === "close") Hub.recDone = false
            }
            onTrim: (a, b) => { post.busy = "trim"; job.command = [root.bin, "trim", post.file, String(a), String(b)]; job.running = true }
        }
    }

    IpcHandler {
        target: "rec"
        function toggle(): void { root.toggle() }
        function stop(): void { if (Hub.recOn) rec.signal(2) }
        // skip the chooser: rec start screen|window|region none|system|mic
        function start(mode: string, audio: string): void { if (!Hub.recOn && !rec.running) root.begin(mode, audio) }
    }
    Connections { target: Hub; function onRecStopRequested() { if (Hub.recOn) rec.signal(2) } }
}
