pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

// Shared state: notifications (server + history), DND, which sheets are open.
Singleton {
    id: root
    property bool powerOpen: false
    property bool centerOpen: false
    property bool keysOpen: false
    property bool calOpen: false
    property bool wifiOpen: false
    property bool btOpen: false
    property bool clipOpen: false
    property bool oshiOpen: false
    // bin/grem-corcho: pupitre (next exams, today's classes), kotoba (due + word of the day), next oshi stream
    property var corcho: ({})
    signal corchoRefresh()
    // focus mode (Focus.qml, from Pupitre's pomodoro): phase "" | trabajo | corto | largo, ends at focusEnd (epoch s)
    property string focusPhase: ""
    property real focusEnd: 0
    property string focusSubject: ""
    // game mode (GameMode.qml): a game is open → no animations / blur / telón
    property bool gameOn: false
    property string gameName: ""
    // screen recorder (Recorder.qml): chooser open, recording now (+ when it started), result card
    property bool recChoose: false
    property bool recOn: false
    property real recStart: 0
    property string recFile: ""
    property bool recDone: false
    signal recStopRequested()
    property real btAnchorX: 99999
    property real wifiAnchorX: 99999     // screen x of the wifi pin's centre (the card opens under it)
    // Gigi's channel, filled by the bar (grem-gigi-live) and read by the calendar
    property string gigiState: "none"
    property string gigiTitle: ""
    property real gigiStart: 0
    property string gigiUrl: "https://www.youtube.com/@holoen_gigimurin/streams"
    property bool dnd: false
    // «telón»: Curtain.qml zips Gigi's hood shut over every screen, then runs `cmd`
    // (log out / reboot / power off). kind: "out" | "brb" | "bye" | "hola"
    signal telon(string kind, string cmd)

    // ── Spotify lyrics (spicetify «letras» → grem-letras-puente → here) ──────
    // the line that's playing right now (romaji for Japanese songs), "" if none
    property string lyric: ""
    property real lyricAt: 0
    Process {
        id: puente
        // not in the nested preview (the real bar owns the port) unless GREMURIN_PUENTE=1
        running: root.serverEnabled || Quickshell.env("GREMURIN_PUENTE") === "1"
        command: ["sh", "-c", "exec \"${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/bin/grem-letras-puente\""]
        stdout: SplitParser {
            onRead: data => {
                let m
                try { m = JSON.parse(data) } catch (e) { return }
                if (m.error) return
                root.lyric = m.playing ? (m.text || "") : ""
                root.lyricAt = Date.now()
            }
        }
        onExited: puenteRetry.start()
    }
    Timer { id: puenteRetry; interval: 15000; onTriggered: puente.running = true }
    // Spotify sends a heartbeat every 2 s while singing; silence = it closed or crashed
    Timer {
        interval: 1000; repeat: true; running: root.lyric !== ""
        onTriggered: if (Date.now() - root.lyricAt > 5000) root.lyric = ""
    }

    // ── Gigi live: pause Spotify while you watch, play it again afterwards ──
    // gigiWatch() is called when you open her stream from the bar. Spotify pauses;
    // once a browser player shows up (the stream) and later goes away / stops /
    // stays paused a minute, Spotify plays again. If you play Spotify yourself
    // meanwhile, or no stream player ever shows up (2 min), it gives up.
    property bool gigiPaused: false
    property real gigiPausedAt: 0
    property bool gigiSeen: false
    property real gigiQuietSince: 0
    function spotify() { return Mpris.players.values.find(p => /spotify/i.test(p.identity || "") || /spotify/i.test(p.dbusName || "")) ?? null }
    function gigiWatch() {
        const sp = spotify()
        if (!sp || !sp.isPlaying) return
        sp.pause()
        gigiPaused = true; gigiPausedAt = Date.now(); gigiSeen = false; gigiQuietSince = 0
        Quickshell.execDetached(["notify-send", "-a", "gigi murin", "-i", Quickshell.env("HOME") + "/.config/gremurin/gigi/gigi-badge.png",
                                 "Spotify en pausa", "vuelve solo cuando cierres el directo de Gigi"])
    }
    Timer {
        interval: 3000; repeat: true; running: root.gigiPaused
        onTriggered: {
            const sp = root.spotify()
            if (!sp) { root.gigiPaused = false; return }
            if (sp.isPlaying) { root.gigiPaused = false; return }          // you pressed play yourself
            const others = Mpris.players.values.filter(p => p !== sp)
            const watching = others.some(p => p.isPlaying)
            if (watching) { root.gigiSeen = true; root.gigiQuietSince = 0; return }
            if (!root.gigiSeen) {
                if (Date.now() - root.gigiPausedAt > 120000) root.gigiPaused = false
                return
            }
            // seen before, not playing now: closed → resume at once; paused → after a minute
            const pausedStream = others.some(p => p.playbackState === MprisPlaybackState.Paused)
            if (!root.gigiQuietSince) root.gigiQuietSince = Date.now()
            if (!pausedStream || Date.now() - root.gigiQuietSince > 60000) {
                sp.play()
                root.gigiPaused = false
            }
        }
    }
    // live pop-ups and history (newest first)
    property var popups: []
    property var history: []
    readonly property bool serverEnabled: Quickshell.env("GREMURIN_NO_NOTIFS") !== "1"

    function dismiss(n) {
        popups = popups.filter(x => x !== n)
        history = history.filter(x => x !== n)
        try { n.dismiss() } catch (e) {}
    }
    function hidePopup(n) { popups = popups.filter(x => x !== n) }
    function clearAll() {
        for (const n of history.slice()) { try { n.dismiss() } catch (e) {} }
        popups = []; history = []
    }

    LazyLoader {
        active: root.serverEnabled
        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => {
                n.tracked = true
                root.history = [n, ...root.history].slice(0, 50)
                if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                    root.popups = [n, ...root.popups].slice(0, 4)
                n.closed.connect(() => {
                    root.popups = root.popups.filter(x => x !== n)
                    root.history = root.history.filter(x => x !== n)
                })
            }
        }
    }
}
