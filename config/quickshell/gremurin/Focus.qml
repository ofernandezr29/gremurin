import QtQuick
import Quickshell
import Quickshell.Io

// Focus mode, driven by Pupitre's pomodoro (it writes ~/.local/state/pupitre/estado.json):
//  * a work phase starts → do-not-disturb on, the telón zips shut for a moment ("a estudiar"),
//    and the bar shows an orange patch counting down (click: open Pupitre)
//  * the break starts → notifications back, the telón says "¡descanso!", the patch turns charcoal
//  * paused / stopped / Pupitre closed → everything back as it was
Scope {
    id: root
    readonly property string path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                                    + "/pupitre/estado.json"
    property string phase: ""
    property bool weSetDnd: false
    property bool started: false

    FileView {
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parse(text())
    }
    function parse(t) {
        let e
        try { e = JSON.parse(t) } catch (x) { return }
        const p = e.pomodoro || {}
        const ph = e.abierta && p.corriendo ? p.fase : ""
        Hub.focusEnd = p.fin || 0
        Hub.focusSubject = p.asignatura || ""
        const first = !root.started
        root.started = true
        if (ph === root.phase) return
        const was = root.phase
        root.phase = ph
        Hub.focusPhase = ph
        if (first) { if (ph === "trabajo" && !Hub.dnd) { Hub.dnd = true; root.weSetDnd = true } return }
        if (ph === "trabajo") {
            if (!Hub.dnd) { Hub.dnd = true; root.weSetDnd = true }
            if (!Hub.gameOn) Hub.telon("foco", "")
        } else {
            if (root.weSetDnd) { Hub.dnd = false; root.weSetDnd = false }
            if ((ph === "corto" || ph === "largo") && was === "trabajo" && !Hub.gameOn) Hub.telon("descanso", "")
        }
    }
}
