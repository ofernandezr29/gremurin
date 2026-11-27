import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "telon"

// «telón»: Gigi's hood over every screen (telon/Telon.qml, same pictures as SDDM and Plymouth).
//  * once per login, when the shell first starts: it is already zipped on the first frame (like the
//    greeter left it), Gigi says hi, and it unzips onto the desktop
//  * Hub.telon(kind, cmd) from the power menu: zips shut, Gigi says bye, then runs cmd
//    (if the session is still there 9 s later — an inhibitor, a cancelled shutdown — it reopens)
//  * "nap": zips shut, suspends, unzips with "good morning!" after waking (unless the lock is up)
//  * lock (bin/grem-lock, hypridle's lock_cmd): "lock" snaps it shut under hyprlock at once,
//    "back" unzips it after unlocking
// ~/.config/gremurin/telon.off turns all of it off.
Scope {
    id: root
    signal go(string kind, string cmd)
    readonly property var captions: ({ hola: "gi murin!", out: "see ya, gremlin", brb: "brb!", bye: "bye bye!",
                                       nap: "nap time, see you", wake: "good morning!", lock: "shh… she's guarding it",
                                       back: "welcome back!", foco: "a estudiar, gremlin", descanso: "¡descanso! estira las patas" })

    // fresh login? Hyprland's instance signature carries its start time (hash_SECONDS_ns), so this is
    // known synchronously and the hood can be up on the very first frame, before the bar or wallpaper
    readonly property bool fresh: {
        const m = /_(\d+)_\d+$/.exec(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "")
        return !!m && Date.now() / 1000 - Number(m[1]) < 25
    }
    property bool shown: fresh
    property bool off: false
    property bool locked: false
    property string intro: ""        // "hola" | "gone", once the check above has answered

    // once per Hyprland instance (a quick shell restart doesn't replay it) + the off switch
    Process {
        running: true
        command: ["sh", "-c", 'c=${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/telon.off; [ -e "$c" ] && { echo off; exit; }; '
                            + 'f=$XDG_RUNTIME_DIR/gremurin-telon-${HYPRLAND_INSTANCE_SIGNATURE:-x}; '
                            + '[ -e "$f" ] && echo seen || { : > "$f"; echo new; }']
        stdout: SplitParser {
            onRead: line => {
                if (line === "off") root.off = true
                // a state, not a signal: this can arrive before the windows below exist
                if (root.fresh) root.intro = line === "new" ? "hola" : "gone"
            }
        }
    }
    Connections {
        target: Hub
        function onTelon(kind, cmd) {
            if (root.off && kind !== "hola") { if (cmd) Quickshell.execDetached(["sh", "-c", cmd]); return }
            root.go(kind, cmd)
        }
    }
    Timer {
        id: rescue
        interval: 9000
        onTriggered: root.go("reopen", "")
    }
    // nap: suspend and wait for logind to say we're awake again (PrepareForSleep false)
    Process {
        id: nap
        command: ["sh", "-c", 'timeout 600 sh -c "gdbus monitor --system --dest org.freedesktop.login1 '
                            + '--object-path /org/freedesktop/login1 | grep -m1 -q \\"PrepareForSleep (false\\"" & '
                            + 'sleep 0.3; systemctl suspend || kill $!; wait']
        onExited: root.go("wake", "")
    }
    IpcHandler {
        target: "telon"
        function hola(): void { Hub.telon("hola", "") }
        function test(kind: string): void { Hub.telon(kind, "") }
        function lock(): void { if (!root.off) root.go("lock", "") }
        function back(): void { if (!root.off) root.go("back", "") }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool lead: modelData === Quickshell.screens[0]
            screen: modelData
            visible: root.shown
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "gremurin-telon"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.shown && !root.locked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Telon {
                id: t
                font: Theme.font
                focus: true
                // a fresh login starts zipped on the first frame
                p: root.fresh ? 1 : 0
                reveal: root.fresh ? 1 : 0
                caption: root.fresh ? root.captions.hola : ""
                Keys.onEscapePressed: if (!t.busy || t.p > 0.99) root.go("reopen", "")
            }
            function hide() { if (win.lead) root.shown = false }
            // every window plays the intro itself (it may exist before or after the answer comes)
            property bool introDone: false
            function startIntro() { if (root.intro && !introDone) { introDone = true; handle(root.intro, "") } }
            Component.onCompleted: Qt.callLater(startIntro)
            Connections {
                target: root
                function onIntroChanged() { win.startIntro() }
            }
            Connections {
                target: root
                function onGo(kind, cmd) { win.handle(kind, cmd) }
            }
            function handle(kind, cmd) {
                {
                    if (kind === "gone") { t.clear(); win.hide(); return }
                    if (kind === "wake" && root.locked) return       // the lock's "back" will open it
                    root.shown = true
                    if (kind === "hola" || kind === "back" || kind === "wake") {
                        if (kind === "back") root.locked = false
                        if (t.p < 0.001) t.shut(root.captions[kind])
                        t.abrir(root.captions[kind], win.hide)
                    } else if (kind === "lock") {
                        rescue.stop()
                        root.locked = true
                        t.shut(root.captions.lock)
                    } else if (kind === "reopen") {
                        rescue.stop()
                        t.holdMs = 0
                        t.abrir(undefined, () => { t.holdMs = 650; win.hide() })
                    } else if (kind === "nap") {
                        t.cerrar(root.captions.nap, () => {
                            if (!win.lead) return
                            if (cmd) nap.running = true
                            else { rescue.interval = 1200; rescue.restart() }   // ipc test: don't really suspend
                        })
                    } else {
                        t.cerrar(root.captions[kind] || "bye bye!", () => {
                            if (!win.lead) return
                            if (cmd) Quickshell.execDetached(["sh", "-c", cmd])
                            rescue.interval = cmd ? 9000 : 1200      // ipc test: reopen soon by itself
                            rescue.restart()
                        })
                    }
                }
            }
        }
    }
}
