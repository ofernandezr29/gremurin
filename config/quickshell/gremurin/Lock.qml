import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "widgets"

// The lock screen, in the shell (replaces hyprlock; bin/grem-lock falls back to hyprlock if the
// shell doesn't answer). ext-session-lock: nothing of the session shows until it unlocks.
// It opens by unzipping the telón; the right password zips it shut, unlocks, and the session's own
// telón (Curtain.qml, shut underneath meanwhile) unzips with "welcome back!". Wrong: the field
// shakes and Gigi ducks. PAM service: hyprlock (auth include login).
//   ipc: qs -c gremurin ipc call lock lock | status
// If the shell ever dies while locked, Hyprland keeps the screen locked (misc.allow_session_lock_restore
// lets you take over from a TTY: `hyprctl --instance 0 dispatch exec hyprlock`).
Scope {
    id: root
    property string buffer: ""
    property string message: ""
    property int fails: 0
    property bool busy: false
    readonly property string user: Quickshell.env("USER") || ""
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"

    signal shakeAll()
    signal closeAll()
    signal openAll()

    // while locked a flag lives in $XDG_RUNTIME_DIR: if the shell restarts with it there (it crashed while
    // locked), it locks again right away; bin/grem-lock also watches and falls back to hyprlock
    readonly property string flag: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/gremurin-locked-"
                                   + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "x")
    Process { id: flagOn; command: ["touch", root.flag] }
    Process { id: flagOff; command: ["rm", "-f", root.flag] }
    Process {
        running: true
        command: ["sh", "-c", "[ -e \"$0\" ] && echo locked", root.flag]
        stdout: SplitParser { onRead: l => { if (l === "locked") root.lockNow() } }
    }

    function lockNow() {
        if (lock.locked) return
        flagOn.running = true
        root.buffer = ""; root.message = ""; root.fails = 0; root.busy = false
        Hub.telon("lock", "")           // the session's telón snaps shut underneath, for later
        lock.locked = true
    }
    function tryUnlock() {
        if (root.busy || !root.buffer) return
        root.busy = true
        root.message = ""
        if (!pam.start()) { root.busy = false; root.message = "no puedo hablar con PAM" }
    }

    PamContext {
        id: pam
        config: Quickshell.env("GREMURIN_PAM_CONFIG") || "hyprlock"
        configDirectory: Quickshell.env("GREMURIN_PAM_DIR") || "/etc/pam.d"
        user: root.user
        onPamMessage: { if (responseRequired) respond(root.buffer) }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.message = "gi murin!"
                root.closeAll()             // every screen zips shut, then the lock goes away
            } else {
                root.busy = false
                root.fails++
                const lines = ["nope! try again", "the grem says no", "huh? that wasn't it", "don't get mad at me!"]
                root.message = lines[(root.fails - 1) % lines.length]
                root.buffer = ""
                root.shakeAll()
            }
        }
        onError: e => { root.busy = false; root.message = "error de PAM: " + PamError.toString(e) }
    }

    WlSessionLock {
        id: lock
        locked: false
        WlSessionLockSurface {
            id: surf
            color: Theme.bg0
            LockFace {
                id: face
                anchors.fill: parent
                user: root.user
                background: "file://" + root.cfg + "/gremurin/wallpapers/lock/gremurin-login.png"
                message: root.message
                busy: root.busy
                fails: root.fails
                onEdited: t => root.buffer = t
                onSubmit: root.tryUnlock()
                Component.onCompleted: {
                    face.text = root.buffer
                    telon.shut("")
                    telon.abrir("shh… she's guarding it")
                    face.grab()
                }
                Connections {
                    target: root
                    function onBufferChanged() { if (face.text !== root.buffer) face.text = root.buffer }
                    function onShakeAll() { face.shake() }
                    function onCloseAll() {
                        face.telon.holdMs = 350
                        face.telon.cerrar("welcome back!", () => {
                            if (!lock.locked) return            // another screen got there first
                            lock.locked = false
                            flagOff.running = true
                            root.busy = false
                            Hub.telon("back", "")
                        })
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): string { root.lockNow(); return "ok" }
        function status(): string { return lock.locked ? "locked" : "unlocked" }
        // tests only (GREMURIN_LOCK_TEST=1): type a password as if from the keyboard (still checked by PAM)
        function type(pw: string): void { if (Quickshell.env("GREMURIN_LOCK_TEST") === "1") { root.buffer = pw; root.tryUnlock() } }
    }
}
