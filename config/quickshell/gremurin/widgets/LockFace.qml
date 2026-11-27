import QtQuick
import ".."
import "../telon"

// The lock screen face (Lock.qml puts one on every screen), in the hood look: the login
// background, the clock, Gigi peeking with her hands on the password field (she ducks when you
// get it wrong and pops back up), the field with the orange edge and red lining. It opens by
// unzipping the telón and zips it shut again when the password is right.
Item {
    id: root
    property string user: ""
    property string background: ""
    property alias text: field.text
    property string message: ""
    property bool busy: false
    property int fails: 0
    property bool focused: true
    readonly property alias telon: tl
    signal submit()
    signal edited(string t)
    function shake() { shakeAnim.restart(); duck.restart() }
    function grab() { field.forceActiveFocus() }

    Rectangle { anchors.fill: parent; color: Theme.bg0 }
    Image { anchors.fill: parent; source: root.background; fillMode: Image.PreserveAspectCrop; asynchronous: false }

    readonly property real s: Math.min(width / 1280, height / 800)

    // clock
    Item {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: 90 * root.s
        width: t.implicitWidth; height: t.implicitHeight
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        Text { x: 6 * root.s; y: 7 * root.s; text: t.text; font: t.font; color: Theme.ink }
        Text { id: t; text: Qt.formatTime(clock.now, "hh:mm"); color: Theme.yellow
               font.family: Theme.font; font.pixelSize: 120 * root.s; font.weight: Font.Black }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: t.bottom; anchors.topMargin: -10 * root.s
            text: clock.now.toLocaleDateString(Qt.locale("es_ES"), "dddd d MMMM").toLowerCase()
            color: Theme.cream; font.family: Theme.font; font.pixelSize: 22 * root.s; font.weight: Font.DemiBold
        }
    }

    // Gigi + the field
    Item {
        id: box
        width: 470 * root.s; height: 86 * root.s
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.6
        property real dx: 0
        transform: Translate { x: box.dx }
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: box; property: "dx"; to: -22 * root.s; duration: 50 }
            NumberAnimation { target: box; property: "dx"; to: 18 * root.s; duration: 70 }
            NumberAnimation { target: box; property: "dx"; to: -12 * root.s; duration: 70 }
            NumberAnimation { target: box; property: "dx"; to: 6 * root.s; duration: 60 }
            NumberAnimation { target: box; property: "dx"; to: 0; duration: 60 }
        }
        // Gigi peeking over the field, hands on its edge (clipped there: she ducks behind it)
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 520 * root.s; height: 260 * root.s
            y: -height + 10 * root.s
            clip: true
            Image {
                id: peek
                source: Qt.resolvedUrl("gigi-peek.png")
                width: parent.width; height: width * 697 / 1460
                y: parent.height - height + peekDrop - bob
                property real peekDrop: 0
                property real bob: 0
                smooth: true; mipmap: true
                rotation: root.fails > 0 && duck.running ? -4 : 0
                SequentialAnimation on peekDrop {
                    id: duck
                    running: false
                    NumberAnimation { to: 140 * root.s; duration: 160; easing.type: Easing.InQuad }
                    PauseAnimation { duration: 380 }
                    NumberAnimation { to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
                }
                SequentialAnimation on bob {      // a little idle bob
                    loops: Animation.Infinite
                    NumberAnimation { to: 6 * root.s; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0; duration: 1800; easing.type: Easing.InOutSine }
                }
            }
        }
        Rectangle { x: 6 * root.s; y: 7 * root.s; width: parent.width; height: parent.height; radius: height / 2; color: Theme.ink }
        Rectangle {
            anchors.fill: parent; radius: height / 2
            color: root.fails > 0 && root.message && !root.text ? Theme.rose : Theme.orange
            border.color: Theme.ink; border.width: 4 * root.s
            Behavior on color { ColorAnimation { duration: 200 } }
            Rectangle { anchors.fill: parent; anchors.margins: 7 * root.s; radius: height / 2; color: "transparent"
                        border.color: Theme.red; border.width: 3 * root.s }
            Rectangle {
                x: 15 * root.s; y: 14 * root.s; width: parent.width - 30 * root.s; height: parent.height - 28 * root.s
                radius: height / 2; color: Theme.cream; border.color: Theme.ink; border.width: 2.5 * root.s
                TextInput {
                    id: field
                    anchors.fill: parent; anchors.leftMargin: 26 * root.s; anchors.rightMargin: 26 * root.s
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password; passwordCharacter: "●"
                    color: Theme.ink; font.family: Theme.font; font.pixelSize: 26 * root.s; font.letterSpacing: 3 * root.s
                    focus: root.focused; clip: true
                    enabled: !root.busy
                    onTextEdited: root.edited(text)
                    onAccepted: root.submit()
                    Keys.onEscapePressed: { text = ""; root.edited("") }
                    Text {
                        visible: !field.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.busy ? "un momento…" : "password pls, " + root.user
                        color: Theme.hair; font.family: Theme.font; font.pixelSize: 24 * root.s; font.weight: Font.DemiBold
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: 18 * root.s
            text: root.message || "who goes there? password, or i bite"
            color: root.fails > 0 && root.message ? Theme.rose : Theme.orange2
            font.family: Theme.font; font.pixelSize: 18 * root.s; font.weight: Font.Bold
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 90 * root.s
        text: "huh? but it was funny! don't get mad at me!"
        color: Theme.cream; opacity: 0.6; font.family: Theme.font; font.pixelSize: 13 * root.s
    }

    // the telón over everything: shut when the lock appears, unzips; zips shut on the right password
    Telon { id: tl; font: Theme.font; z: 100 }
    MouseArea { anchors.fill: parent; z: -1; onClicked: root.grab() }
}
