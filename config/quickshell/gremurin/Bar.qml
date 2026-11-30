import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Widgets
import "widgets"

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    margins { top: 6; left: 10; right: 10 }
    implicitHeight: content.implicitHeight
    // only the band pushes windows down; the clock tag hangs over them
    exclusiveZone: content.bandBottom + 2
    // and only the band + the tag take clicks, the rest of the panel is see-through
    mask: Region { item: content.bandItem; Region { item: content.tagItem } }
    color: "transparent"
    WlrLayershell.namespace: "gremurin-bar"

    // ---------- helpers ----------
    function hypr(lua, legacy) { Hyprland.dispatch(Hyprland.usingLua ? lua : legacy) }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    readonly property var hmon: Hyprland.monitorFor(bar.screen)
    readonly property int activeWs: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : 1
    readonly property var wsList: {
        const ws = Hyprland.workspaces.values.filter(w => w.id > 0)
        let max = 5
        for (const w of ws) max = Math.max(max, w.id)
        const out = []
        for (let i = 1; i <= Math.min(max, 10); i++) {
            const w = ws.find(x => x.id === i)
            out.push({ id: i, active: i === bar.activeWs,
                       occupied: !!w && w.toplevels.values.length > 0, urgent: !!w && w.urgent })
        }
        return out
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property var battery: UPower.displayDevice

    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNet: wifiDev ? wifiDev.networks.values.find(n => n.connected) ?? null : null
    readonly property bool wiredUp: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    // MPRIS doesn't push the position: ask for it every second while playing
    Timer { interval: 1000; repeat: true; running: bar.player && bar.player.isPlaying; onTriggered: bar.player.positionChanged() }

    // cpu / ram / disks / cpu temperature, one small shell read every 3 s
    property var cpuPrev: null
    property var sysItems: []
    function gib(kb) { const g = kb / 1048576; return g >= 100 ? Math.round(g) + "G" : g.toFixed(1) + "G" }
    Process {
        id: sysProc
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable|GPUReclaim):' /proc/meminfo; "
                  + "df -kP / /home 2>/dev/null | tail -n +2; "
                  + "t=$(grep -l x86_pkg_temp /sys/class/thermal/thermal_zone*/type 2>/dev/null | head -1); "
                  + "[ -n \"$t\" ] && echo temp $(cat ${t%type}temp)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const L = text.trim().split("\n")
                const out = []
                // cpu: delta of busy / total since the last read
                const c = L[0].trim().split(/\s+/).slice(1).map(Number)
                const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
                let cpu = 0
                if (bar.cpuPrev) {
                    const dt = total - bar.cpuPrev.total, di = idle - bar.cpuPrev.idle
                    cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0
                }
                bar.cpuPrev = { total: total, idle: idle }
                const tl = L.find(l => l.startsWith("temp "))
                const temp = tl ? Math.round(Number(tl.split(" ")[1]) / 1000) : -1
                out.push({ icon: "\u{f04c5}", value: cpu, label: Math.round(cpu * 100) + "%",
                           detail: temp >= 0 ? temp + "°C" : Math.round(cpu * 100) + "%" })
                // ram
                const mt = Number((L.find(l => l.startsWith("MemTotal")) || "0 0").split(/\s+/)[1])
                // GPUReclaim: pages the GPU driver keeps pooled but hands back under
                // pressure; MemAvailable doesn't count them, so add them as available
                const ma = Number((L.find(l => l.startsWith("MemAvailable")) || "0 0").split(/\s+/)[1])
                         + Number((L.find(l => l.startsWith("GPUReclaim")) || "0 0").split(/\s+/)[1])
                if (mt > 0) {
                    const used = Math.max(0, mt - ma)
                    out.push({ icon: "\u{f035b}", value: used / mt, label: Math.round(used / mt * 100) + "%",
                               detail: bar.gib(used) + "/" + bar.gib(mt) })
                }
                // disks: / and /home (if it's its own partition)
                const seen = {}
                for (const l of L) {
                    const f = l.trim().split(/\s+/)
                    if (f.length < 6 || !f[0].startsWith("/") || seen[f[0]]) continue
                    seen[f[0]] = true
                    // like df: used / (used + available), free = what you can actually write
                    const usedK = Number(f[2]), availK = Number(f[3]), mnt = f[5]
                    if (!(usedK + availK > 0)) continue
                    const v = usedK / (usedK + availK)
                    out.push({ icon: mnt === "/home" ? "\u{f02dc}" : "\u{f02ca}", value: v,
                               label: Math.ceil(v * 100) + "%", detail: bar.gib(availK) + " libre" })
                }
                bar.sysItems = out
            }
        }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: sysProc.running = true }

    // is Gigi live? (grem-gigi-live reads her channel's public /live page)
    property string gigiState: "none"
    property string gigiTitle: ""
    property real gigiStart: 0
    property string gigiUrl: "https://www.youtube.com/@holoen_gigimurin/streams"
    Process {
        id: gigiProc
        command: ["sh", "-c", "\"${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/bin/grem-gigi-live\""]
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text.trim()) } catch (e) { return }
                // a failed check keeps what we knew (unless we knew nothing)
                if (r.state === "error" && bar.gigiState !== "none") return
                const wasLive = bar.gigiState === "live"
                bar.gigiState = r.state
                bar.gigiTitle = r.title || ""
                bar.gigiStart = r.start || 0
                if (r.url) bar.gigiUrl = r.url
                if (bar.screen === Quickshell.screens[0]) {
                    Hub.gigiState = bar.gigiState; Hub.gigiTitle = bar.gigiTitle
                    Hub.gigiStart = bar.gigiStart; Hub.gigiUrl = bar.gigiUrl
                }
                // only the first screen's bar sends the notification
                if (r.state === "live" && !wasLive && bar.screen === Quickshell.screens[0])
                    bar.run("notify-send -a 'gigi murin' -i \"$HOME/.config/gremurin/gigi/gigi-badge.png\" '¡Gigi está en directo!' "
                            + JSON.stringify(bar.gigiTitle).replace(/'/g, "'\\''").replace(/^"|"$/g, "'"))
            }
        }
    }
    Timer {
        // every 3 min; every minute when a scheduled stream is about to start
        interval: bar.gigiState === "upcoming" && bar.gigiStart > 0 && bar.gigiStart - clock.date.getTime() / 1000 < 900 ? 60000 : 180000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: gigiProc.running = true
    }


    BarContent {
        id: content
        anchors.fill: parent

        wsModel: bar.wsList
        title: {
            const t = Hyprland.activeToplevel
            return t && t.workspace && t.workspace.id === bar.activeWs ? (t.title || "") : ""
        }
        timeText: Qt.formatDateTime(clock.date, "hh:mm")
        dateText: Qt.formatDateTime(clock.date, "ddd d MMM").toLowerCase()
        volume: bar.sink && bar.sink.audio ? bar.sink.audio.volume : 0
        muted: bar.sink && bar.sink.audio ? bar.sink.audio.muted : false
        battery: bar.battery && bar.battery.isLaptopBattery ? bar.battery.percentage : -1
        charging: bar.battery ? (bar.battery.state === UPowerDeviceState.Charging || bar.battery.state === UPowerDeviceState.FullyCharged) : false
        batState: !bar.battery ? ""
                : bar.battery.state === UPowerDeviceState.Charging ? "charging"
                : bar.battery.state === UPowerDeviceState.FullyCharged ? "full"
                : bar.battery.state === UPowerDeviceState.PendingCharge ? "plugged" : "discharging"
        batSecs: !bar.battery ? 0 : bar.battery.state === UPowerDeviceState.Charging ? bar.battery.timeToFull : bar.battery.timeToEmpty
        batRate: bar.battery ? Math.abs(bar.battery.changeRate) : 0
        // fast = taking in ≥ 0.35 C (≈25 W on the 70 Wh battery); normal USB-C/standard
        // charging sits well under that
        fastCharge: !!bar.battery && bar.battery.state === UPowerDeviceState.Charging
                    && bar.battery.energyCapacity > 0
                    && Math.abs(bar.battery.changeRate) / bar.battery.energyCapacity >= 0.35
        mediaTitle: bar.player ? (bar.player.trackTitle || bar.player.identity || "") : ""
        mediaPlaying: bar.player ? bar.player.isPlaying : false
        mediaArtist: bar.player ? (bar.player.trackArtist || "") : ""
        mediaArt: bar.player ? (bar.player.trackArtUrl || "") : ""
        // the lyric line from Spotify (spicetify «letras»), only while Spotify is the one playing
        mediaLyric: bar.player && bar.player.isPlaying && /spotify/i.test(bar.player.identity || "") ? Hub.lyric : ""
        mediaPos: bar.player && bar.player.positionSupported ? bar.player.position : 0
        mediaLen: bar.player && bar.player.lengthSupported ? bar.player.length : 0
        mediaCanSeek: bar.player ? bar.player.canSeek : false
        notifCount: Hub.history.length
        dnd: Hub.dnd
        btCount: bar.btConnected.length
        wifiState: bar.wiredUp && !bar.wifiNet ? 3 : !bar.wifiDev ? -1 : !Networking.wifiEnabled ? 0 : bar.wifiNet ? 2 : 1
        wifiSignal: bar.wifiNet ? bar.wifiNet.signalStrength : 0
        sysItems: bar.sysItems
        gigiState: bar.gigiState
        gigiTitle: bar.gigiTitle
        gigiStart: bar.gigiStart
        now: clock.date
        recOn: Hub.recOn
        recStart: Hub.recStart
        onRecClick: Hub.recStopRequested()
        word: Hub.corcho && Hub.corcho.kotoba ? Hub.corcho.kotoba.word : null
        onWordClick: bar.run("$HOME/Proyectos/kotoba/kotoba.sh")
        focusPhase: Hub.focusPhase
        focusEnd: Hub.focusEnd
        focusSubject: Hub.focusSubject
        onFocusClick: bar.run("$HOME/Proyectos/pupitre/pupitre.sh")
        gameOn: Hub.gameOn
        gameName: Hub.gameName
        onGameClick: Quickshell.execDetached(["qs", "-c", "gremurin", "ipc", "call", "game", "off"])
        btState: !bar.btAdapter ? -1 : !bar.btAdapter.enabled ? 0 : bar.btConnected.length > 0 ? 2 : 1

        trayModel: SystemTray.items
        trayCount: SystemTray.items.values.length
        trayDelegate: Component {
            Item {
                id: ti
                required property var modelData
                width: 18; height: 18
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                IconImage { anchors.fill: parent; source: ti.modelData.icon; implicitSize: 18 }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: e => {
                        if (e.button === Qt.RightButton || ti.modelData.onlyMenu) {
                            const p = ti.mapToItem(null, 0, ti.height + 8)
                            ti.modelData.display(bar, p.x, p.y)
                        } else if (e.button === Qt.MiddleButton) ti.modelData.secondaryActivate()
                        else ti.modelData.activate()
                    }
                    onWheel: w => ti.modelData.scroll(w.angleDelta.y, false)
                }
            }
        }

        onLauncher: b => b === Qt.RightButton ? bar.run("${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/bin/grem-wall next")
                                             : bar.run("${XDG_CONFIG_HOME:-$HOME/.config}/gremurin/bin/grem-launch")
        onWorkspace: id => bar.hypr(`hl.dsp.focus({ workspace = ${id} })`, `workspace ${id}`)
        onWorkspaceScroll: d => bar.hypr(`hl.dsp.focus({ workspace = "${d > 0 ? "e-1" : "e+1"}" })`, `workspace ${d > 0 ? "e-1" : "e+1"}`)
        onVolumeScroll: d => { if (bar.sink && bar.sink.audio) bar.sink.audio.volume = Math.max(0, Math.min(1.5, bar.sink.audio.volume + d * 0.05)) }
        onVolumeClick: b => {
            if (b === Qt.RightButton) bar.run("pavucontrol || pwvucontrol || true")
            else if (bar.sink && bar.sink.audio) bar.sink.audio.muted = !bar.sink.audio.muted
        }
        onMediaAction: w => {
            if (!bar.player) return
            if (w === "next") bar.player.next()
            else if (w === "prev") bar.player.previous()
            else bar.player.togglePlaying()
        }
        onMediaSeek: f => { if (bar.player && bar.player.canSeek) bar.player.position = f * bar.player.length }
        onMediaClick: b => {
            if (!bar.player) return
            if (b === Qt.RightButton) bar.player.next()
            else if (b === Qt.MiddleButton) bar.player.previous()
            else bar.player.togglePlaying()
        }
        onClockClick: b => Hub.calOpen = !Hub.calOpen
        onBellClick: b => { if (b === Qt.RightButton) Hub.dnd = !Hub.dnd; else Hub.centerOpen = !Hub.centerOpen }
        onPower: Hub.powerOpen = true
        onGigiClick: b => {
            if (b === Qt.RightButton) gigiProc.running = true      // check again now
            else {
                bar.run("xdg-open " + JSON.stringify(bar.gigiUrl))
                if (bar.gigiState === "live") Hub.gigiWatch()      // pause Spotify while you watch
            }
        }
        onSysClick: b => bar.run(b === Qt.RightButton ? "$HOME/Proyectos/baul/baul.sh ~ || xdg-open ~"
                                                      : "kitty --class gremurin-float -e btop")
        onWifiClick: (b, cx) => {
            if (b === Qt.RightButton) { Networking.wifiEnabled = !Networking.wifiEnabled; return }
            Hub.wifiAnchorX = cx + bar.margins.left
            Hub.wifiOpen = !Hub.wifiOpen
        }
        onBtClick: (b, cx) => {
            if (b === Qt.RightButton) { if (bar.btAdapter) bar.btAdapter.enabled = !bar.btAdapter.enabled; return }
            Hub.btAnchorX = cx + bar.margins.left
            Hub.btOpen = !Hub.btOpen
        }
    }
}
