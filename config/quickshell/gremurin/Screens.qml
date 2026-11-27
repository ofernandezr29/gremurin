import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Screens wizard: plug an HDMI / DP screen in and this asks what to do with it
// (mirror, extend left/right/above, only the new one, only the laptop), applies it
// through GremPantallas (hypr/gremurin/pantallas.lua) and asks "looks ok?" with a
// countdown that goes back if you can't see anything. Screens you ticked
// "don't ask again" for get their mode applied silently (grem-pantallas remember).
// Super+Shift+P (or the laptop's display key) opens it by hand.
Scope {
    id: root
    readonly property string tool: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/gremurin/bin/grem-pantallas"

    property bool open: false
    property string step: "pick"
    property var target: null             // the external screen being configured (scan entry)
    property string current: ""           // mode GremPantallas has for it now
    property string prevMode: ""          // to go back to on "undo" / timeout
    property int selected: 0
    property int side: 1
    property bool remember: false
    property int countdown: 15

    property var known: []                // external screens seen connected (names)
    property bool firstScan: true
    property bool manual: false           // opened from the keybind

    function info(t) {
        if (!t) return ""
        const bits = [t.name]
        if (t.pretty && t.pretty !== t.name) bits.push(t.pretty)
        if (t.width > 0) bits.push(t.width + "×" + t.height + (t.refresh ? " @ " + t.refresh + " Hz" : ""))
        return bits.join(" · ")
    }
    function tileFor(mode) {
        if (mode === "mirror") return { sel: 0, side: root.side }
        if (mode === "left") return { sel: 1, side: 0 }
        if (mode === "right") return { sel: 1, side: 1 }
        if (mode === "above") return { sel: 1, side: 2 }
        if (mode === "only-ext") return { sel: 2, side: root.side }
        if (mode === "only-int") return { sel: 3, side: root.side }
        return { sel: 0, side: 1 }        // new screen: suggest mirror (what you usually want for a projector / TV)
    }
    function notify(text) {
        if (Quickshell.env("GREMURIN_NO_NOTIFS") === "1") { console.log("screens:", text); return }   // nested preview
        Quickshell.execDetached(["notify-send", "-a", "gremurin", "-i",
                                 Quickshell.env("HOME") + "/.config/gremurin/gigi/gigi-badge.png", "screens", text])
    }

    function ask(t, status) {
        target = t
        current = status
        prevMode = status
        const p = tileFor(status)
        selected = p.sel; side = p.side
        remember = t.remembered !== ""
        step = "pick"
        open = true
    }
    function apply(mode) {
        if (!target) return
        prevMode = current
        const p = tileFor(mode)
        selected = p.sel; side = p.side
        run(["set", mode, target.name])
        current = mode
        // nothing to confirm when you keep the laptop panel as it was
        if (mode === "only-int") { finish(); return }
        countdown = 15
        step = "confirm"
    }
    function finish() {
        if (target && target.key)
            run(["remember", target.key, remember ? current : ""])
        open = false
        step = "pick"
    }
    function undo() {
        if (target) run(["set", prevMode !== "" ? prevMode : "right", target.name])
        current = prevMode
        step = "pick"
    }
    function run(args) { Quickshell.execDetached([root.tool].concat(args)) }

    // ── watching the outputs ──────────────────────────────────────────
    Process {
        id: scan
        command: [root.tool, "scan"]
        stdout: StdioCollector { onStreamFinished: root.scanned(text) }
    }
    function rescan() { if (!scan.running) scan.running = true; else again.start() }
    Timer { id: again; interval: 400; onTriggered: root.rescan() }
    Timer { id: settle; interval: 700; onTriggered: root.rescan() }

    function scanned(text) {
        let d
        try { d = JSON.parse(text) } catch (e) { return }
        const ext = d.screens.filter(s => !s.internal)
        const hasInternal = d.screens.some(s => s.internal)
        const names = ext.map(s => s.name)
        const fresh = ext.filter(s => !known.includes(s.name))
        const startup = firstScan
        known = names
        firstScan = false

        if (manual) {
            manual = false
            const t = ext.find(s => s.name === d.ext) || ext[0]
            if (!t) { notify("no other screen plugged in"); return }
            ask(t, d.ext === t.name ? d.mode : "")
            return
        }
        // the screen we were asking about went away
        if (open && target && !names.includes(target.name)) { open = false; step = "pick" }
        if (!hasInternal || fresh.length === 0) return

        const t = fresh[0]
        if (startup && d.ext === t.name && d.mode !== "") return     // pantallas.lua already restored it
        if (t.remembered !== "") {
            run(["set", t.remembered, t.name])
            const words = { mirror: "mirrored", left: "extended to the left", right: "extended to the right",
                            above: "extended above", "only-ext": "only on the new screen", "only-int": "only on the laptop" }
            notify((t.pretty || t.name) + ": " + (words[t.remembered] || t.remembered) + "  (Super+Shift+P to change)")
            return
        }
        ask(t, "")
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) { if (ev.name.startsWith("monitor")) settle.restart() }
    }
    Component.onCompleted: settle.start()

    // "looks ok?" countdown
    Timer {
        interval: 1000; repeat: true
        running: root.open && root.step === "confirm"
        onTriggered: {
            root.countdown -= 1
            if (root.countdown <= 0) root.undo()
        }
    }

    IpcHandler {
        target: "screens"
        function open(): void { root.manual = true; root.rescan() }
        function close(): void { root.open = false }
        // scripting / tests: choose a mode in the open wizard, then answer "looks ok?"
        function choose(mode: string): void { if (root.open && root.step === "pick") root.apply(mode) }
        function keep(): void { if (root.step === "confirm") root.finish() }
        function undo(): void { if (root.step === "confirm") root.undo() }
        function remember(): void { root.remember = !root.remember }
    }

    // ── the sheet, on every lit screen (mirror / only-ext move it around) ──
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.open
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "gremurin-screens"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle { anchors.fill: parent; color: Theme.bg0; opacity: 0.72 }
            MouseArea { anchors.fill: parent; onClicked: if (root.step === "pick") root.open = false }

            ScreensCard {
                id: card
                anchors.centerIn: parent
                focus: true
                step: root.step
                selected: root.selected
                side: root.side
                remember: root.remember
                countdown: root.countdown
                current: root.current
                screenName: root.target ? root.target.name : ""
                screenInfo: root.info(root.target)
                onPick: i => root.selected = i
                onPickSide: i => { root.selected = 1; root.side = i }
                onToggleRemember: root.remember = !root.remember
                onChosen: m => root.apply(m)
                onKeep: root.finish()
                onUndo: root.undo()
                Keys.onPressed: e => {
                    if (root.step === "confirm") {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.finish()
                        else if (e.key === Qt.Key_Escape) root.undo()
                        return
                    }
                    if (e.key === Qt.Key_Escape) root.open = false
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) root.selected = (root.selected + 3) % 4
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) root.selected = (root.selected + 1) % 4
                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) { root.selected = 1; root.side = (root.side + 2) % 3 }
                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) { root.selected = 1; root.side = (root.side + 1) % 3 }
                    else if (e.key === Qt.Key_R) root.remember = !root.remember
                    else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_4) root.selected = e.key - Qt.Key_1
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.apply(card.mode)
                }
                MouseArea { anchors.fill: parent; z: -1 }
            }
        }
    }
}
