import QtQuick
import ".."

// The workspace tag (WorkspaceOsd.qml): when you change workspace a cream hood tag drops on its
// two drawstrings from under the bar, swinging the way you went, with the number big, how many
// windows are there, a little zipper with the pull on that workspace, and Gigi peeking over it.
Item {
    id: root
    property int number: 1
    property int count: 0
    property int total: 5
    property real drop: 0            // 0 tucked under the bar … 1 down
    property real swing: 0           // degrees
    readonly property int cordLen: 26
    width: 220; height: cordLen + tag.height + 70

    transform: Rotation { origin.x: root.width / 2; origin.y: 0; angle: root.swing }

    Item {
        id: hang
        width: parent.width; height: parent.height
        y: -(root.cordLen + tag.height + 40) * (1 - root.drop)

        // drawstrings
        Canvas {
            id: cords
            width: parent.width; height: root.cordLen + 60
            onPaint: {
                const c = getContext("2d"); c.reset()
                const cx = width / 2
                for (const s of [-1, 1]) {
                    const x0 = cx + s * 32, x1 = cx + s * (tag.width / 2 - 18), y1 = root.cordLen + 52
                    for (const pass of [0, 1]) {
                        c.beginPath(); c.moveTo(x0, 0)
                        c.bezierCurveTo(x0, y1 * 0.6, x1, y1 * 0.4, x1, y1)
                        c.lineCap = "round"; c.lineWidth = pass ? 3 : 6
                        c.strokeStyle = pass ? Theme.cream : Theme.ink; c.stroke()
                    }
                }
            }
            Component.onCompleted: requestPaint()
        }
        // Gigi peeking over the tag (her cut-out ends at the mouth: the tag hides that)
        Image {
            source: Qt.resolvedUrl("gigi-head.png")
            width: 108; height: width * 357 / 512
            anchors.horizontalCenter: parent.horizontalCenter
            y: tag.y - height + 26
            smooth: true; mipmap: true
        }
        Item {
            id: tag
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.cordLen + 44
            width: 168; height: 132
            Rectangle { x: 5; y: 5; width: parent.width; height: parent.height; radius: 16; color: Theme.ink }
            Rectangle {
                id: card
                anchors.fill: parent; radius: 16
                color: Theme.cream; border.color: Theme.ink; border.width: Theme.stroke
                Rectangle { anchors.fill: parent; anchors.margins: 4; radius: 12; color: "transparent"
                            border.color: Theme.red; border.width: 1.6; opacity: 0.85 }
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        x: index === 0 ? 12 : card.width - 24; y: 9
                        width: 12; height: 12; radius: 6
                        color: Theme.silver; border.color: Theme.ink; border.width: 1.5
                        Rectangle { anchors.centerIn: parent; width: 4.5; height: 4.5; radius: 2.25; color: Theme.bg1 }
                    }
                }
                Rectangle { x: card.width - 18; y: card.height - 18; width: 7; height: 7; radius: 3.5; color: Theme.red }
                // the number, orange with an ink outline and hard shadow
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: 4; y: 10 + 4
                       text: root.number; font.family: Theme.font; font.pixelSize: 66; font.weight: Font.Black; color: Theme.ink }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 10
                       text: root.number; font.family: Theme.font; font.pixelSize: 66; font.weight: Font.Black
                       color: Theme.orange; style: Text.Outline; styleColor: Theme.ink }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 84
                    text: root.count === 0 ? "vacío" : root.count === 1 ? "1 ventana" : root.count + " ventanas"
                    color: root.count ? Theme.red : Theme.hair
                    font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black
                }
                // a tiny zipper: one tooth per workspace, the pull on this one
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 106
                    width: root.total * 12; height: 14
                    Rectangle { y: 4; width: parent.width; height: 6; radius: 3; color: Theme.bg2 }
                    Repeater {
                        model: root.total
                        Rectangle {
                            required property int index
                            x: index * 12 + 3; y: index % 2 ? 3 : 5
                            width: 6; height: 5; radius: 1
                            color: index + 1 === root.number ? "transparent" : Theme.silver
                        }
                    }
                    Rectangle {
                        x: (root.number - 1) * 12 + 6 - width / 2; y: 0
                        width: 10; height: 14; radius: 3
                        color: Theme.silver; border.color: Theme.ink; border.width: 1.3
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 4; height: 4; radius: 2; color: Theme.rose }
                    }
                }
            }
        }
    }
}
