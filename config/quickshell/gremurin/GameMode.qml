import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Game mode: while a game window is open (Steam games, gamescope, Isaac, .exe through Proton/Wine,
// Minecraft, osu!, RetroArch, plus your own regexes in ~/.config/gremurin/juegos.txt) Hyprland's
// animations, blur and shadows go off and the shell skips the telón / workspace curtain / corkboard.
// Everything comes back (hyprctl reload) when the last game closes. The yellow gamepad pull on the
// bar ends it by hand (it stays off until those games are closed).
Scope {
    id: root
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string builtin: "^(steam_app_\\d+|gamescope|.*isaac.*|.*\\.exe|minecraft.*|osu!?|retroarch|dolphin-emu|pcsx2.*|rpcs3|yuzu|ryujinx|cemu)$"
    property bool suppressed: false

    function check() { debounce.restart() }
    Timer { id: debounce; interval: 500; onTriggered: if (!clients.running) clients.running = true }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (["openwindow", "closewindow", "fullscreen", "windowtitle", "windowtitlev2"].includes(e.name)) root.check()
        }
    }
    Component.onCompleted: root.check()

    Process {
        id: clients
        command: ["sh", "-c", "hyprctl clients -j; printf '\\n---\\n'; cat \"" + root.cfg + "/gremurin/juegos.txt\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [json, extra] = text.split("\n---")
                let list = []
                try { list = JSON.parse(json) } catch (e) { return }
                const res = [new RegExp(root.builtin, "i")]
                for (const l of (extra || "").split("\n").map(s => s.trim()).filter(s => s && !s.startsWith("#")))
                    try { res.push(new RegExp(l, "i")) } catch (e) {}
                const game = list.find(c => res.some(r => r.test(c.class || "") || r.test(c.initialClass || "")))
                root.apply(game ? (game.title || game.class) : "")
            }
        }
    }
    function apply(name) {
        if (!name) { root.suppressed = false }
        const want = !!name && !root.suppressed
        Hub.gameName = name
        if (want === Hub.gameOn) return
        Hub.gameOn = want
        if (want)
            Quickshell.execDetached(["hyprctl", "eval", "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })"])
        else
            Quickshell.execDetached(["hyprctl", "reload"])
    }
    IpcHandler {
        target: "game"
        function off(): void { root.suppressed = true; root.apply(Hub.gameName) }
        function status(): string { return Hub.gameOn ? "on: " + Hub.gameName : "off" }
    }
}
