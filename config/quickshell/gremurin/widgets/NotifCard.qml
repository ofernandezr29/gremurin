import QtQuick
import ".."

// One notification, in the hood's look: charcoal card with a hard ink shadow,
// orange edge + red lining (red edge when critical), an orange hang tag with a
// silver eyelet for the app name, and a zipper strip as the time-left fuse.
Item {
    id: root
    property string app: ""
    property string summary: ""
    property string body: ""
    property string image: ""       // url or empty
    property bool critical: false
    property var actions: []        // [{text, invoke()}]
    property real progress: -1      // 0..1 time left (for the fuse), -1 hides
    signal closed()
    signal activated()

    width: 360
    implicitHeight: card.height + 5

    Rectangle { x: 5; y: 5; width: card.width; height: card.height; radius: 14; color: Theme.ink }
    Rectangle {
        id: card
        width: parent.width - 5
        height: col.implicitHeight + 20
        radius: 14
        color: Theme.bg1
        border.color: root.critical ? Theme.red : Theme.orange; border.width: 2.5
        clip: true
        // red lining just inside the edge
        Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 11; color: "transparent"
                    border.color: root.critical ? Theme.rose : Theme.red; border.width: 1.5; opacity: 0.8 }

        Column {
            id: col
            x: 12; y: 10; width: parent.width - 24
            spacing: 8
            // header: an orange hang tag with a silver eyelet and the app name
            Row {
                spacing: 8
                width: parent.width
                Item {
                    height: 22; width: appTxt.implicitWidth + 34
                    Rectangle { x: 2; y: 2; width: parent.width - 2; height: 20; radius: 6; color: Theme.ink }
                    Rectangle {
                        width: parent.width - 2; height: 20; radius: 6
                        color: root.critical ? Theme.red : Theme.orange
                        border.color: Theme.ink; border.width: 1.5
                        Rectangle { x: 6; y: 5; width: 10; height: 10; radius: 5; color: Theme.silver
                                    border.color: Theme.ink; border.width: 1.2
                                    Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Theme.bg0 } }
                        Txt { id: appTxt; x: 22; anchors.verticalCenter: parent.verticalCenter
                              text: (root.app || "gremlin mail").toLowerCase(); font.pixelSize: 11
                              color: root.critical ? Theme.cream : Theme.ink }
                    }
                }
                Item { width: parent.width - 20 - 8 - (appTxt.implicitWidth + 34) - 8; height: 1 }
                Text {
                    text: "\u{f0156}"; font.family: Theme.icons; font.pixelSize: 16
                    color: x1.containsMouse ? Theme.rose : Theme.muted
                    MouseArea { id: x1; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: root.closed() }
                }
            }
            Row {
                spacing: 10
                width: parent.width
                Rectangle {
                    visible: root.image.length > 0
                    width: 52; height: 52; radius: 12; color: Theme.bg2
                    border.color: Theme.hair; border.width: 1.5
                    clip: true
                    Image { anchors.fill: parent; anchors.margins: 2; source: root.image; fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(104, 104); asynchronous: true }
                }
                Column {
                    width: parent.width - (root.image.length > 0 ? 62 : 0)
                    spacing: 3
                    Text {
                        width: parent.width
                        text: root.summary; color: Theme.cream
                        font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    }
                    Text {
                        visible: text.length > 0
                        width: parent.width
                        text: root.body; color: Theme.muted; textFormat: Text.StyledText
                        font.family: Theme.font; font.pixelSize: 13
                        wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                    }
                }
            }
            Row {
                visible: root.actions.length > 0
                spacing: 6
                Repeater {
                    model: root.actions
                    Rectangle {
                        required property var modelData
                        height: 24; width: at.implicitWidth + 20; radius: 12
                        color: am.containsMouse ? Theme.orange : Theme.bg2
                        border.color: am.containsMouse ? Theme.ink : Theme.hair; border.width: 1.5
                        Txt { id: at; anchors.centerIn: parent; text: modelData.text; font.pixelSize: 12
                              color: am.containsMouse ? Theme.ink : Theme.cream }
                        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.invoke() }
                    }
                }
            }
        }
        // time left: a little zipper that closes as it runs out
        Item {
            visible: root.progress >= 0
            anchors.bottom: parent.bottom; anchors.bottomMargin: 6
            x: 14; width: parent.width - 28; height: 5
            clip: true
            Rectangle { anchors.fill: parent; radius: 2; color: Theme.bg2 }
            Row {
                width: parent.width * Math.max(0, root.progress); clip: true
                spacing: 2
                Repeater { model: Math.max(0, Math.ceil((card.width - 28) / 5))
                           Rectangle { required property int index; width: 3; height: 3; y: index % 2 ? 0 : 2; color: Theme.silver } }
            }
        }
        MouseArea { z: -1; anchors.fill: parent; onClicked: root.activated() }
    }
}
