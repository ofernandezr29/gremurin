import QtQuick
import ".."

// The whole bar, data-only (no Quickshell services) so it can be previewed
// offscreen. Bar.qml feeds it live data.
//
// Shape: Gigi's hood. One strip of hoodie fabric (Hood) with cat ears over
// the middle. On it, in her jacket's look (2026-11-27): charcoal patches with the
// red lining, workspaces as a little zipper, buttons as silver zipper pulls, the
// window title on a cream hang tag; the clock is her hood tag hanging from the two
// drawstrings, tucked under the band (nothing shows) until you hover.
Item {
    id: root
    property var wsModel: []
    property string title: ""
    property string timeText: "00:00"
    property string dateText: ""
    property real volume: 0.5
    property bool muted: false
    property real battery: -1          // 0..1, -1 = no battery
    property bool charging: false
    // hover details for the battery: "charging" | "discharging" | "full" | "plugged" (not charging)
    property string batState: ""
    property real batSecs: 0           // UPower's time to full / to empty, 0 = still estimating
    property real batRate: 0           // watts in or out
    property bool fastCharge: false    // charging hard enough to count as fast (set by Bar.qml)
    property string mediaTitle: ""
    property bool mediaPlaying: false
    property string mediaArtist: ""
    property string mediaArt: ""
    property string mediaLyric: ""
    property real mediaPos: 0
    property real mediaLen: 0
    property bool mediaCanSeek: false
    property string netName: ""
    property bool netUp: false
    property int notifCount: 0
    property bool dnd: false
    property var trayModel: []
    property int trayCount: 0
    property Component trayDelegate: null
    property int btState: -1           // -1 no adapter, 0 off, 1 on, 2 = something connected
    property string btName: ""
    property int wifiState: -1         // -1 no wifi card, 0 off, 1 on but not connected, 2 connected, 3 wired
    property real wifiSignal: 0
    property int btCount: 0            // connected devices
    property string gigiState: "none"  // none | upcoming | live | error
    property string gigiTitle: ""
    property real gigiStart: 0
    property var now: new Date()
    property var sysItems: []          // [{icon, value, label, detail}] for the system pocket
    property bool recOn: false         // the screen recorder is running (Recorder.qml)
    property var word: null            // Kotoba's word of the day, on the clock tag
    property string focusPhase: ""     // Pupitre's pomodoro (Focus.qml): trabajo | corto | largo
    property real focusEnd: 0
    property string focusSubject: ""
    property bool gameOn: false        // game mode (GameMode.qml)
    property string gameName: ""
    property real recStart: 0

    // what the panel needs to know: the band (exclusive zone) and the hanging tag (input mask)
    readonly property alias bandItem: bandHit
    readonly property alias tagItem: tagZone
    readonly property int bandBottom: hood.bandBottom + Theme.shadow

    signal launcher(var button)
    signal workspace(int id)
    signal workspaceScroll(int delta)
    signal volumeScroll(int delta)
    signal volumeClick(var button)
    signal mediaClick(var button)
    signal mediaAction(string what)
    signal mediaSeek(real fraction)
    signal clockClick(var button)
    signal netClick(var button)
    signal bellClick(var button)
    signal power()
    signal btClick(var button, real centerX)
    signal wifiClick(var button, real centerX)
    signal sysClick(var button)
    signal gigiClick(var button)
    signal recClick()
    signal wordClick()
    signal focusClick()
    signal gameClick()

    implicitHeight: hood.bandBottom + clock.height + 4

    function volIcon() {
        if (muted || volume <= 0.001) return "\u{f075f}"   // md-volume_off
        if (volume < 0.34) return "\u{f057f}"
        if (volume < 0.67) return "\u{f0580}"
        return "\u{f057e}"
    }
    function batIcon() {
        if (charging) return "\u{f0084}"
        const lv = Math.round(battery * 10)
        const icons = ["\u{f008e}","\u{f007a}","\u{f007b}","\u{f007c}","\u{f007d}","\u{f007e}","\u{f007f}","\u{f0080}","\u{f0081}","\u{f0082}","\u{f0079}"]
        return icons[Math.max(0, Math.min(10, lv))]
    }
    function batDetail() {
        const t = s => { const m = Math.round(s / 60); return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + "m" }
        const w = batRate > 0.05 ? " · " + batRate.toFixed(batRate < 10 ? 1 : 0) + "W" : ""
        if (batState === "full") return "cargada"
        if (batState === "plugged") return "enchufada, sin cargar"
        if (batSecs <= 0) return (fastCharge ? "carga rápida · " : "") + "calculando…" + w
        if (batState === "charging") return (fastCharge ? "carga rápida · " : "") + "llena en " + t(batSecs) + w
        return "quedan " + t(batSecs) + w
    }
    readonly property bool lowBattery: battery >= 0 && battery < 0.2 && !charging

    Hood {
        id: hood
        width: parent.width
        cordGap: 64
        tone: Theme.orange
    }
    // her ahoge, in front of the band, out of the eyelet between the ears
    Ahoge {
        id: ahoge
        z: 1
        baseX: hood.ahogeX; baseY: hood.ahogeY
        len: hood.ahogeY - 4
    }
    // the band's rectangle, for the input mask
    Item { id: bandHit; y: hood.bandTop; width: parent.width; height: hood.bandBottom - hood.bandTop + Theme.shadow }

    readonly property int midY: hood.bandTop + hood.bandH / 2 + 1

    // ---------- left: grem sitting on the hood, workspaces pocket, window title ----------
    GremButton {
        id: grem
        size: 46
        x: 8; y: hood.bandTop + hood.bandH / 2 - size / 2 - 1
        onClicked: b => root.launcher(b)
    }
    Row {
        id: left
        x: grem.x + grem.width + 6
        y: root.midY - height / 2
        spacing: 10
        Workspaces {
            id: ws
            model: root.wsModel
            onActivate: id => root.workspace(id)
            onScrolled: d => root.workspaceScroll(d)
        }
        SysPocket {
            id: sys
            visible: root.sysItems.length > 0
            anchors.verticalCenter: parent.verticalCenter
            items: root.sysItems
            onClicked: b => root.sysClick(b)
        }
        // the window title on a cream hang tag with a silver eyelet
        Item {
            id: titleTag
            // the title only gets the room left before the ears; too little → hide it
            readonly property real room: hood.cx - hood.earDx - 24 - left.x - ws.width - (sys.visible ? sys.width + 10 : 0) - 36 - 30
            visible: root.title.length > 0 && room >= 70
            anchors.verticalCenter: parent.verticalCenter
            width: titleTxt.width + 30 + Theme.shadow; height: 22 + Theme.shadow
            Rectangle { x: Theme.shadow; y: Theme.shadow; width: parent.width - Theme.shadow; height: 22; radius: 5; color: Theme.ink }
            Rectangle {
                width: parent.width - Theme.shadow; height: 22; radius: 5
                color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                rotation: -1.2
                Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5
                            color: Theme.silver; border.color: Theme.ink; border.width: 1.3
                            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Theme.orange } }
                Txt {
                    id: titleTxt
                    x: 22
                    text: root.title
                    font.pixelSize: 12
                    width: Math.min(implicitWidth, Math.max(0, titleTag.room)); elide: Text.ElideRight
                }
            }
        }
    }

    // ---------- centre: the clock tag, tucked under the band until you hover ----------
    readonly property int tagDownY: hood.bandTop + hood.bandH + 2
    property bool dropped: false
    readonly property bool wantDrop: centreHover.hovered || clock.hovered
    onWantDropChanged: {
        if (wantDrop) { liftTimer.stop(); if (!dropped) { dropped = true; clock.sway(); ahoge.boing() } }
        else liftTimer.restart()
    }
    Timer { id: liftTimer; interval: 700; onTriggered: root.dropped = false }

    // hovering the middle of the hood (between the ears) drops the tag
    Item {
        x: hood.cx - hood.earDx; y: hood.bandTop
        width: hood.earDx * 2; height: hood.bandBottom - hood.bandTop
        HoverHandler { id: centreHover }
        TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; onTapped: (ev, b) => root.clockClick(b) }
    }
    // the tag slides inside this clip, behind the band
    Item {
        id: tagClip
        z: -1
        x: hood.cx - clock.width / 2 - 20; y: hood.bandTop + 6
        width: clock.width + 40; height: root.height - y
        clip: true
        ClockTag {
            id: clock
            x: 20
            y: (root.dropped ? root.tagDownY : hood.bandBottom - height - 10) - tagClip.y
            Behavior on y { SpringAnimation { spring: 3.2; damping: 0.28; epsilon: 0.25 } }
            interactive: root.dropped
            cordGap: hood.cordGap
            timeText: root.timeText
            dateText: root.dateText
            onClicked: b => root.clockClick(b)
            word: root.word
            onWordClicked: root.wordClick()
        }
    }
    // input mask for the dropped tag (zero height while tucked)
    Item {
        id: tagZone
        x: tagClip.x; y: hood.bandBottom
        width: tagClip.width
        height: root.dropped ? root.tagDownY + clock.height - hood.bandBottom : 0
    }

    // ---------- right: media pocket, tray, status pocket, pins ----------
    Row {
        id: right
        anchors.right: parent.right; anchors.rightMargin: 12 + Theme.shadow
        y: root.midY - height / 2
        spacing: 8

        // game mode: a little pull with a gamepad (animations, blur and the telón are off meanwhile)
        Pin {
            visible: root.gameOn
            anchors.verticalCenter: parent.verticalCenter
            tone: Theme.yellow; iconColor: Theme.ink
            icon: "\u{f0eb5}"
            onClicked: root.gameClick()
        }
        // focus mode: Pupitre's pomodoro counting down (her yellow patch while studying, charcoal on a break)
        Pocket {
            id: focusPatch
            visible: root.focusPhase.length > 0
            anchors.verticalCenter: parent.verticalCenter
            tone: root.focusPhase === "trabajo" ? Theme.yellow : Theme.bg1
            lining: root.focusPhase === "trabajo" ? Theme.red : Theme.lime
            clickable: true
            padding: 9
            onClicked: root.focusClick()
            property real tick: Date.now()
            Timer { running: focusPatch.visible; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: focusPatch.tick = Date.now() }
            readonly property int secsLeft: Math.max(0, Math.round(root.focusEnd - tick / 1000))
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Ico { text: root.focusPhase === "trabajo" ? "\u{f00ba}" : "\u{f0176}"
                      color: root.focusPhase === "trabajo" ? Theme.ink : Theme.lime }
                Txt {
                    text: (root.focusPhase === "trabajo" ? (root.focusSubject || "a estudiar") : "descanso") + " · "
                          + Math.floor(focusPatch.secsLeft / 60) + ":" + String(focusPatch.secsLeft % 60).padStart(2, "0")
                    font.pixelSize: 13; color: root.focusPhase === "trabajo" ? Theme.ink : Theme.cream
                }
            }
        }
        // recording: a scarf-red patch with a blinking dot and the time; click stops
        Pocket {
            visible: root.recOn
            anchors.verticalCenter: parent.verticalCenter
            tone: Theme.red
            lining: Theme.cream
            clickable: true
            padding: 9
            onClicked: root.recClick()
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    width: 10; height: 10; radius: 5; color: Theme.cream; anchors.verticalCenter: parent.verticalCenter
                    SequentialAnimation on opacity { running: root.recOn; loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
                }
                Txt {
                    id: recTxt
                    property real tick: Date.now()
                    Timer { running: root.recOn; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: recTxt.tick = Date.now() }
                    readonly property int secs: Math.max(0, Math.floor(tick / 1000 - root.recStart))
                    text: "rec " + Math.floor(secs / 60) + ":" + String(secs % 60).padStart(2, "0")
                    font.pixelSize: 13; color: Theme.cream
                }
            }
        }
        MediaPocket {
            visible: root.mediaTitle.length > 0
            anchors.verticalCenter: parent.verticalCenter
            title: root.mediaTitle
            artist: root.mediaArtist
            art: root.mediaArt
            lyric: root.mediaLyric
            playing: root.mediaPlaying
            position: root.mediaPos
            length: root.mediaLen
            canSeek: root.mediaCanSeek
            onAction: w => root.mediaAction(w)
            onSeek: f => root.mediaSeek(f)
        }
        Pocket {
            visible: root.trayCount > 0
            anchors.verticalCenter: parent.verticalCenter
            tone: Theme.bg1
            padding: 9
            Row {
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter
                Repeater { model: root.trayModel; delegate: root.trayDelegate }
            }
        }
        // status patch: volume · battery (turns scarf red when the battery is low)
        Pocket {
            anchors.verticalCenter: parent.verticalCenter
            tone: root.lowBattery ? Theme.red : Theme.bg1
            lining: root.lowBattery ? Theme.yellow : Theme.red
            clickable: true
            padding: 9
            onClicked: b => root.volumeClick(b)
            onScrolled: d => root.volumeScroll(d)
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Ico { text: root.volIcon(); color: root.muted ? Theme.rose : Theme.orange2 }
                Txt { text: root.muted ? "shh" : Math.round(root.volume * 100) + "%"; font.pixelSize: 13; color: Theme.cream }
                Rectangle { visible: root.battery >= 0; width: 1.5; height: 14; color: Theme.silver; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
                // hovering the battery swaps the % for the time left / to full
                Row {
                    visible: root.battery >= 0
                    spacing: 6
                    anchors.verticalCenter: parent.verticalCenter
                    HoverHandler { id: batHover }
                    // fast charge: rose battery with a second yellow bolt tucked against it
                    Row {
                        spacing: -3
                        anchors.verticalCenter: parent.verticalCenter
                        Ico { text: root.batIcon(); color: root.fastCharge ? Theme.rose : root.charging ? Theme.yellow : Theme.orange2 }
                        Ico { visible: root.fastCharge; text: "\u{f140b}"; color: Theme.yellow
                              font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                    }
                    Txt { text: batHover.hovered ? Math.round(root.battery * 100) + "% · " + root.batDetail()
                                                 : Math.round(root.battery * 100) + "%"
                          font.pixelSize: 13; color: Theme.cream }
                }
            }
        }
        GigiLive {
            anchors.verticalCenter: parent.verticalCenter
            state_: root.gigiState
            title: root.gigiTitle
            start: root.gigiStart
            now: root.now
            onClicked: b => root.gigiClick(b)
        }
        // wi-fi: signal bars on a pin (cream when connected); the card opens under it
        Pin {
            id: wifiPin
            visible: root.wifiState >= 0
            anchors.verticalCenter: parent.verticalCenter
            tone: root.wifiState >= 2 ? Theme.cream : root.wifiState === 1 ? Theme.bg1 : Theme.bg2
            hoverTone: Theme.orange2
            icon: root.wifiState === 3 ? "\u{f0200}"
                : root.wifiState === 2 ? ["\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"][Math.max(0, Math.min(3, Math.floor(root.wifiSignal * 4 - 0.001)))]
                : root.wifiState === 1 ? "\u{f092d}" : "\u{f092e}"
            iconColor: root.wifiState >= 2 ? Theme.ink : root.wifiState === 1 ? Theme.cream : Theme.muted
            onClicked: b => root.wifiClick(b, wifiPin.mapToItem(null, wifiPin.size / 2, 0).x)
        }
        // bluetooth: charcoal pull when on, dimmed when off, yellow + counter when something is connected
        Pin {
            id: btPin
            visible: root.btState >= 0
            anchors.verticalCenter: parent.verticalCenter
            tone: root.btState === 2 ? Theme.yellow : root.btState === 1 ? Theme.bg1 : Theme.bg2
            hoverTone: Theme.orange2
            icon: root.btState === 0 ? "\u{f00b2}" : root.btState === 2 ? "\u{f00b1}" : "\u{f00af}"
            iconColor: root.btState === 0 ? Theme.muted : root.btState === 2 ? Theme.ink : Theme.cream
            onClicked: b => root.btClick(b, btPin.mapToItem(null, btPin.size / 2, 0).x)
            Rectangle {
                visible: root.btCount > 0
                x: btPin.size - 12; y: -6
                width: Math.max(16, btn.implicitWidth + 7); height: 16; radius: 8
                color: Theme.yellow; border.color: Theme.ink; border.width: 1.5
                Txt { id: btn; anchors.centerIn: parent; text: root.btCount; font.pixelSize: 10 }
            }
        }
        // notifications: a charcoal pull with the counter as a tiny red badge
        Pin {
            id: bell
            anchors.verticalCenter: parent.verticalCenter
            icon: root.dnd ? "\u{f009b}" : "\u{f009a}"
            onClicked: b => root.bellClick(b)
            Rectangle {
                visible: root.notifCount > 0
                x: bell.size - 12; y: -6
                width: Math.max(16, cnt.implicitWidth + 7); height: 16; radius: 8
                color: Theme.red; border.color: Theme.ink; border.width: 1.5
                Txt { id: cnt; anchors.centerIn: parent; text: root.notifCount; color: Theme.cream; font.pixelSize: 10 }
            }
        }
        // power: the scarf-red pull
        Pin {
            anchors.verticalCenter: parent.verticalCenter
            tone: Theme.red; hoverTone: Theme.rose; hoverIconColor: Theme.cream
            icon: "\u{f0425}"
            onClicked: root.power()
        }
    }
}
