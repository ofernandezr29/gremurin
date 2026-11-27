// gremurin — SDDM login. Gigi (her official pfp) guards the door.
// The screen opens by unzipping Gigi's hood (telon/Telon.qml, shared with the
// Quickshell session intro/outro and Plymouth) and zips shut again on login.
import QtQuick
import "telon"

Rectangle {
    id: root
    width: 1920; height: 1200
    color: c.bg0

    // ---------- palette (same as the rest of gremurin) ----------
    QtObject {
        id: c
        readonly property color bg0: "#121315"
        readonly property color bg1: "#1c1d21"
        readonly property color bg2: "#2a2b31"
        readonly property color hair: "#5a3a28"
        readonly property color caramel: "#e3c28c"
        readonly property color cream: "#fff4e6"
        readonly property color muted: "#a8a4a6"
        readonly property color ink: "#0d0d10"
        readonly property color orange: "#fb9a2c"
        readonly property color orange2: "#ffc06a"
        readonly property color yellow: "#ffcf3f"
        readonly property color rose: "#ff4f6d"
        readonly property color pink: "#ff8fab"
        readonly property color red: "#c8172f"
        readonly property color silver: "#c9ccd3"
    }
    readonly property real s: Math.min(width / 1920, height / 1200)   // layout scale
    function px(v) { return Math.round(v * s) }

    FontLoader { id: gluten; source: "Gluten.ttf" }
    readonly property string font: gluten.status === FontLoader.Ready ? gluten.font.family : "sans-serif"

    // ---------- state ----------
    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property string message: ""
    property int fails: 0

    Repeater { id: users; model: userModel
        Item { property string uname: model.name || ""; property string rname: model.realName || "" } }
    Repeater { id: sessions; model: sessionModel
        Item { property string sname: model.name || "" } }
    function userName() {
        if (users.count === 0) return userEntry.text || userModel.lastUser || ""
        const it = users.itemAt(userIndex); return it ? it.uname : (userModel.lastUser || "")
    }
    function userLabel() { const it = users.itemAt(userIndex); return (it && (it.rname || it.uname)) || userName() || "gremlin" }
    function sessionName() { const it = sessions.itemAt(sessionIndex); return it ? it.sname : "Hyprland" }

    function doLogin() {
        if (busy || pass.text.length === 0) return
        busy = true
        message = "opening the door…"
        telon.cerrar("gi murin!")
        sddm.login(userName(), pass.text, sessionIndex)
    }
    // power: zip the hood shut first, then go
    function power(what) {
        if (telon.busy) return
        if (what === "suspend") { sddm.suspend(); return }
        telon.cerrar(what === "reboot" ? "brb!" : "bye bye!", () => what === "reboot" ? sddm.reboot() : sddm.powerOff())
    }
    Connections {
        target: sddm
        function onLoginSucceeded() { root.busy = false; root.message = "gi murin!" }
        function onLoginFailed() {
            root.busy = false
            root.fails++
            const lines = ["nope! try again", "the grem says no", "huh? that wasn't it", "don't get mad at me!"]
            root.message = lines[(root.fails - 1) % lines.length]
            pass.text = ""
            telon.abrir(root.message, () => { shake.restart(); pass.forceActiveFocus() })
            pass.forceActiveFocus()
        }
    }

    // ---------- background ----------
    Image {
        anchors.fill: parent
        source: config.background || "gremurin-login.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // the X tape patch and the fang tag from her hood, drifting a little
    Repeater {
        model: [ { x: 0.11, y: 0.22, r: -10, src: "telon/xtape.png", w: 240, h: 160 },
                 { x: 0.87, y: 0.20, r: 12,  src: "telon/fang.png",  w: 150, h: 150 },
                 { x: 0.13, y: 0.74, r: 14,  src: "telon/fang.png",  w: 120, h: 120 },
                 { x: 0.88, y: 0.70, r: 8,   src: "telon/xtape.png", w: 200, h: 133 } ]
        Image {
            required property var modelData
            required property int index
            source: modelData.src; smooth: true; mipmap: true
            width: px(modelData.w); height: px(modelData.h)
            x: root.width * modelData.x - width / 2
            y: root.height * modelData.y - height / 2 + bob
            rotation: modelData.r + bob * 0.4
            property real bob: 0
            SequentialAnimation on bob {
                loops: Animation.Infinite
                NumberAnimation { to: px(10); duration: 2400 + index * 300; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 2400 + index * 300; easing.type: Easing.InOutSine }
            }
        }
    }

    // ---------- clock ----------
    Item {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: px(70)
        width: timeTxt.implicitWidth; height: timeTxt.implicitHeight
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        Text { x: px(7); y: px(7); text: timeTxt.text; font: timeTxt.font; color: c.ink }
        Text { id: timeTxt; text: Qt.formatTime(clock.now, "hh:mm"); color: c.yellow
               font.family: root.font; font.pixelSize: px(150); font.weight: Font.Black }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: timeTxt.bottom; anchors.topMargin: -px(14)
            text: Qt.formatDate(clock.now, "dddd d MMMM").toLowerCase()
            color: c.cream; font.family: root.font; font.pixelSize: px(26); font.weight: Font.DemiBold
        }
    }

    // ---------- the card ----------
    Item {
        id: cardBox
        width: px(660); height: px(330)
        anchors.horizontalCenter: parent.horizontalCenter
        y: px(520)
        property real dx: 0
        transform: Translate { x: cardBox.dx }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: cardBox; property: "dx"; to: -px(22); duration: 50 }
            NumberAnimation { target: cardBox; property: "dx"; to: px(18); duration: 70 }
            NumberAnimation { target: cardBox; property: "dx"; to: -px(12); duration: 70 }
            NumberAnimation { target: cardBox; property: "dx"; to: px(6); duration: 60 }
            NumberAnimation { target: cardBox; property: "dx"; to: 0; duration: 60 }
        }

        // Gigi's pfp badge sitting on top of the card (assets/gigi/gigi-pfp.png, scripts/make-pfp.py)
        Image {
            id: grem
            source: "gigi-pfp.png"
            width: px(230); height: width
            anchors.horizontalCenter: parent.horizontalCenter
            y: -height + px(24) + hop
            z: 2
            smooth: true; mipmap: true
            property real hop: 0
            rotation: root.fails > 0 && shake.running ? -8 : 0
            Behavior on rotation { NumberAnimation { duration: 120 } }
            SequentialAnimation on hop {
                loops: Animation.Infinite
                PauseAnimation { duration: 2600 }
                NumberAnimation { to: -px(16); duration: 180; easing.type: Easing.OutQuad }
                NumberAnimation { to: 0; duration: 420; easing.type: Easing.OutBounce }
            }
        }

        Rectangle { x: px(9); y: px(9); width: parent.width; height: parent.height; radius: px(28); color: c.ink }
        Rectangle {
            id: card
            width: parent.width; height: parent.height; radius: px(28)
            color: c.bg1; border.color: c.ink; border.width: px(4)
            clip: true

            // the hood band along the top: orange, stitch, silver zipper, jagged teeth
            Rectangle { width: parent.width; height: px(60); radius: px(28); color: c.orange }
            Rectangle { y: px(24); width: parent.width; height: px(40); color: c.bg1 }
            Row {
                x: px(20); y: px(14); spacing: px(6)
                Repeater { model: 40; Rectangle { width: px(8); height: px(2); radius: 1; color: c.ink; opacity: 0.35 } }
            }
            Canvas {
                id: hem
                y: px(24); width: parent.width; height: px(22)
                onPaint: {
                    const g = getContext("2d"); g.reset()
                    const k = root.s, z = 5 * k, depth = 13 * k, S = 3 * k
                    const TW = [34, 24, 40, 28, 30], TD = [1, 0.7, 1.2, 0.8, 0.95]
                    function teeth(ox, oy) {
                        g.beginPath(); g.moveTo(ox, oy + z)
                        let x = 0, i = 0
                        while (x < width) {
                            const w = TW[i % 5] * k
                            g.lineTo(ox + x + w * 0.45, oy + z + depth * TD[i % 5]); g.lineTo(ox + x + w, oy + z)
                            x += w; i++
                        }
                        g.closePath()
                    }
                    g.lineJoin = "round"
                    teeth(S, S); g.fillStyle = c.ink; g.fill()
                    teeth(0, 0); g.fillStyle = "#dc8726"; g.fill(); g.lineWidth = 1.6 * k; g.strokeStyle = c.ink; g.stroke()
                    g.fillStyle = "#2a2b31"; g.fillRect(0, 0, width, z)
                    g.fillStyle = c.silver
                    for (let x = 2; x < width; x += 5 * k) g.fillRect(x, (Math.round(x / 5) % 2 ? 0.5 : 1.8) * k, 3 * k, 2.6 * k)
                }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: px(62)
                spacing: px(16)

                // user (cycles if there is more than one)
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: px(14)
                    Text {
                        visible: users.count > 1
                        text: "‹"; color: lu.containsMouse ? c.yellow : c.muted
                        font.family: root.font; font.pixelSize: px(40); font.weight: Font.Black
                        anchors.verticalCenter: parent.verticalCenter
                        MouseArea { id: lu; anchors.fill: parent; anchors.margins: -px(8); hoverEnabled: true
                                    onClicked: root.userIndex = (root.userIndex + users.count - 1) % users.count }
                    }
                    Text {
                        visible: users.count > 0
                        text: root.userLabel()
                        color: c.cream; font.family: root.font; font.pixelSize: px(44); font.weight: Font.Black
                    }
                    // no user list (hidden users / test mode): type the name
                    TextInput {
                        id: userEntry
                        visible: users.count === 0
                        width: px(360); horizontalAlignment: TextInput.AlignHCenter
                        text: userModel.lastUser || ""
                        color: c.cream; font.family: root.font; font.pixelSize: px(44); font.weight: Font.Black
                        KeyNavigation.tab: pass
                        onAccepted: pass.forceActiveFocus()
                        Text { visible: userEntry.text.length === 0; anchors.centerIn: parent; text: "who's there?"
                               color: c.hair; font: userEntry.font }
                    }
                    Text {
                        visible: users.count > 1
                        text: "›"; color: ru.containsMouse ? c.yellow : c.muted
                        font.family: root.font; font.pixelSize: px(40); font.weight: Font.Black
                        anchors.verticalCenter: parent.verticalCenter
                        MouseArea { id: ru; anchors.fill: parent; anchors.margins: -px(8); hoverEnabled: true
                                    onClicked: root.userIndex = (root.userIndex + 1) % users.count }
                    }
                }

                // password band-aid + go button
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: px(14)
                    Item {
                        width: px(470); height: px(84)
                        Rectangle { x: px(5); y: px(6); width: parent.width; height: parent.height; radius: height / 2; color: c.ink }
                        Rectangle {
                            id: field
                            anchors.fill: parent; radius: height / 2
                            color: root.message.length && root.fails > 0 && !root.busy && pass.text.length === 0 ? c.rose : c.orange
                            border.color: c.ink; border.width: px(4)
                            Behavior on color { ColorAnimation { duration: 200 } }
                            // red lining inside the orange edge, like the active window
                            Rectangle { anchors.fill: parent; anchors.margins: px(6); radius: height / 2; color: "transparent"
                                        border.color: c.red; border.width: px(3) }
                            // cream pad holding the input
                            Rectangle {
                                x: px(14); y: px(13); width: parent.width - px(28); height: parent.height - px(26)
                                radius: height / 2; color: c.cream; border.color: c.ink; border.width: px(2.5)
                                TextInput {
                                    id: pass
                                    anchors.fill: parent; anchors.leftMargin: px(26); anchors.rightMargin: px(26)
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    passwordCharacter: "●"
                                    color: c.ink; selectionColor: c.orange
                                    font.family: root.font; font.pixelSize: px(28); font.letterSpacing: px(3)
                                    focus: true
                                    clip: true
                                    enabled: !root.busy
                                    onAccepted: root.doLogin()
                                    Keys.onEscapePressed: { text = ""; root.message = "" }
                                    onTextChanged: if (text.length && root.fails) root.message = ""
                                    Text {
                                        visible: pass.text.length === 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "password pls"
                                        color: c.hair; font.family: root.font; font.pixelSize: px(26); font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                    }
                    // the red-pink eye: log in
                    Item {
                        width: px(84); height: px(84)
                        Rectangle { x: px(5); y: px(6); width: parent.width; height: parent.height; radius: width / 2; color: c.ink }
                        Rectangle {
                            anchors.fill: parent; radius: width / 2
                            color: goM.pressed ? c.pink : c.rose
                            border.color: c.ink; border.width: px(4)
                            scale: goM.containsMouse ? 1.06 : 1
                            Behavior on scale { NumberAnimation { duration: 90 } }
                            Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: px(3)
                                   text: root.busy ? "…" : "›"; color: c.cream
                                   font.family: root.font; font.pixelSize: px(52); font.weight: Font.Black }
                            Rectangle { x: parent.width * 0.62; y: parent.height * 0.18; width: px(10); height: width; radius: width / 2; color: "white" }
                        }
                        MouseArea { id: goM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: px(30)
                    text: keyboard.capsLock ? "caps lock is on, gremlin" : (root.message || "huh? but it was funny!")
                    color: keyboard.capsLock || root.fails > 0 && root.message.length ? c.rose : c.muted
                    font.family: root.font; font.pixelSize: px(20); font.weight: Font.DemiBold
                }

                // session picker
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: px(10)
                    Text { text: "‹"; color: ls.containsMouse ? c.yellow : c.caramel; font.family: root.font; font.pixelSize: px(26); font.weight: Font.Black
                           visible: sessions.count > 1
                           MouseArea { id: ls; anchors.fill: parent; anchors.margins: -px(8); hoverEnabled: true
                                       onClicked: root.sessionIndex = (root.sessionIndex + sessions.count - 1) % sessions.count } }
                    Rectangle {
                        height: px(34); width: sessTxt.implicitWidth + px(30); radius: height / 2
                        color: c.bg2; border.color: c.ink; border.width: px(2.5)
                        anchors.verticalCenter: parent.verticalCenter
                        Text { id: sessTxt; anchors.centerIn: parent; text: root.sessionName().toLowerCase()
                               color: c.orange2; font.family: root.font; font.pixelSize: px(17); font.weight: Font.Bold }
                    }
                    Text { text: "›"; color: rs.containsMouse ? c.yellow : c.caramel; font.family: root.font; font.pixelSize: px(26); font.weight: Font.Black
                           visible: sessions.count > 1
                           MouseArea { id: rs; anchors.fill: parent; anchors.margins: -px(8); hoverEnabled: true
                                       onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessions.count } }
                }
            }
        }
        // the active window's edge: orange with the red lining
        Rectangle { anchors.fill: card; radius: px(28); color: "transparent"; border.color: c.orange; border.width: px(5) }
        Rectangle { anchors.fill: card; anchors.margins: px(7); radius: px(22); color: "transparent"; border.color: c.red; border.width: px(2.5); opacity: 0.9 }
    }

    // ---------- power tags, bottom right (above the hem) ----------
    Row {
        anchors.right: parent.right; anchors.rightMargin: px(40)
        anchors.bottom: parent.bottom; anchors.bottomMargin: px(140)
        spacing: px(14)
        Repeater {
            model: [ { label: "nap",     tone: c.orange2, ok: sddm.canSuspend,  act: () => root.power("suspend") },
                     { label: "reboot",  tone: c.orange,  ok: sddm.canReboot,   act: () => root.power("reboot") },
                     { label: "bye bye", tone: c.red,     ok: sddm.canPowerOff, act: () => root.power("poweroff") } ]
            Item {
                required property var modelData
                visible: modelData.ok
                width: lbl.implicitWidth + px(84); height: px(48)
                Rectangle { x: px(4); y: px(5); width: parent.width; height: parent.height; radius: height / 2; color: c.ink }
                Rectangle {
                    anchors.fill: parent; radius: height / 2
                    y: pm.containsMouse ? -px(2) : 0
                    color: modelData.tone; border.color: c.ink; border.width: px(3)
                    Rectangle { anchors.centerIn: parent; anchors.horizontalCenterOffset: px(8); width: lbl.implicitWidth + px(26); height: parent.height - px(14); radius: height / 2
                                color: c.cream; border.color: c.ink; border.width: px(2) }
                    // eyelet, as on her hood's tags
                    Rectangle { x: px(12); anchors.verticalCenter: parent.verticalCenter; width: px(10); height: width; radius: width / 2
                                color: c.silver; border.color: c.ink; border.width: px(2) }
                    Text { id: lbl; anchors.centerIn: parent; anchors.horizontalCenterOffset: px(8); text: modelData.label; color: c.ink
                           font.family: root.font; font.pixelSize: px(18); font.weight: Font.Black }
                }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
            }
        }
    }

    // wordmark, bottom left
    Text {
        anchors.left: parent.left; anchors.leftMargin: px(44)
        anchors.bottom: parent.bottom; anchors.bottomMargin: px(140)
        text: "gremurin"
        color: c.cream; opacity: 0.8
        font.family: root.font; font.pixelSize: px(30); font.weight: Font.Black
    }

    // Gigi's hood over everything: starts zipped (as Plymouth / the session left it) and unzips
    Telon { id: telon; z: 100; font: root.font }

    Component.onCompleted: {
        telon.shut("")
        telon.abrir("who's there?")
        ;(users.count === 0 && !userEntry.text) ? userEntry.forceActiveFocus() : pass.forceActiveFocus()
    }
}
