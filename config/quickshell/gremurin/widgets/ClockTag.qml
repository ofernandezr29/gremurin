import QtQuick
import ".."

// The hoodie's drawstrings hanging from the band, holding the clock tag.
// Pivot is at the top (where the cords leave the eyelets) so it swings
// like a real tag; it sways on hover and when the minute changes.
Item {
    id: root
    property string timeText: "00:00"
    property string dateText: ""
    property var word: null           // Kotoba's word of the day {jp, rd, es} (bin/grem-corcho), under the date
    property int cordGap: 64          // distance between the two eyelets
    property int cordLen: 16
    signal clicked(var button)
    signal wordClicked()

    readonly property alias tag: tag
    readonly property bool hovered: mouse.containsMouse
    property bool interactive: true
    function sway() { swing.restart() }
    width: Math.max(cordGap + 16, tag.width)
    height: cordLen + tag.height + Theme.shadow + 4

    property bool ready: false
    Component.onCompleted: ready = true
    onTimeTextChanged: if (ready) swing.restart()

    transform: Rotation { id: rot; origin.x: root.width / 2; origin.y: 0; angle: 0 }
    SequentialAnimation {
        id: swing
        NumberAnimation { target: rot; property: "angle"; to: 4; duration: 160; easing.type: Easing.OutQuad }
        NumberAnimation { target: rot; property: "angle"; to: -2.6; duration: 320; easing.type: Easing.InOutQuad }
        NumberAnimation { target: rot; property: "angle"; to: 1.4; duration: 300; easing.type: Easing.InOutQuad }
        NumberAnimation { target: rot; property: "angle"; to: 0; duration: 260; easing.type: Easing.OutQuad }
    }

    // cords: cream, with an ink outline, slightly bowed toward the middle
    Canvas {
        id: cords
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const cx = width / 2, g = root.cordGap / 2, y1 = root.cordLen + 6
            for (const s of [-1, 1]) {
                const x0 = cx + s * g, x1 = cx + s * (tag.width / 2 - 14)
                for (const pass of [0, 1]) {
                    c.beginPath()
                    c.moveTo(x0, 0)
                    c.bezierCurveTo(x0, y1 * 0.6, x1, y1 * 0.4, x1, y1)
                    c.lineCap = "round"
                    c.lineWidth = pass === 0 ? 6 : 3
                    c.strokeStyle = pass === 0 ? Theme.ink : Theme.cream
                    c.stroke()
                }
            }
        }
    }

    // the tag itself, like the little tag on her hood: cream card, hard shadow, silver
    // eyelets the cords go through and the red dot
    Item {
        id: tag
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.cordLen + 2
        width: Math.max(108, col.implicitWidth + 30); height: col.implicitHeight + 14
        Rectangle { x: Theme.shadow; y: Theme.shadow; width: parent.width; height: parent.height; radius: 12; color: Theme.ink }
        Rectangle {
            id: card
            anchors.fill: parent
            radius: 12
            color: mouse.containsMouse ? Theme.blonde : Theme.cream
            border.color: Theme.ink; border.width: Theme.stroke
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    x: index === 0 ? 10 : card.width - 18; y: 6
                    width: 9; height: 9; radius: 4.5
                    color: Theme.silver; border.color: Theme.ink; border.width: 1.5
                    Rectangle { anchors.centerIn: parent; width: 3.5; height: 3.5; radius: 1.75; color: Theme.bg1 }
                }
            }
            // red lining just inside the edge
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 9; color: "transparent"
                        border.color: Theme.red; border.width: 1.4; opacity: 0.85 }
            // the red dot from her tag
            Rectangle { x: card.width - 14; y: card.height - 13; width: 6; height: 6; radius: 3; color: Theme.red }
            Column {
                id: col
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                spacing: -3
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: undefined
                    text: root.timeText; font.pixelSize: 21; font.weight: Font.Black
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: undefined
                    text: root.dateText; font.pixelSize: 11; color: Theme.red
                }
                // word of the day: a stitched line, the reading over the word (furigana), the meaning under it
                Item {
                    visible: !!root.word
                    width: Math.max(wordCol.implicitWidth, 80); height: wordCol.implicitHeight + 12
                    anchors.horizontalCenter: parent.horizontalCenter
                    Row {
                        y: 5; anchors.horizontalCenter: parent.horizontalCenter; spacing: 3
                        Repeater { model: 10; Rectangle { width: 4; height: 1.3; radius: 0.6; color: Theme.ink; opacity: 0.3 } }
                    }
                    Column {
                        id: wordCol
                        y: 10; anchors.horizontalCenter: parent.horizontalCenter
                        spacing: -2
                        Text { visible: !!(root.word && root.word.rd); anchors.horizontalCenter: parent.horizontalCenter
                               text: root.word ? root.word.rd : ""; color: Theme.red; font.pixelSize: 9; font.weight: Font.Bold }
                        Text { anchors.horizontalCenter: parent.horizontalCenter
                               text: root.word ? root.word.jp : ""; color: Theme.ink; font.pixelSize: 20; font.weight: Font.Bold }
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: undefined
                              text: root.word ? root.word.es : ""; font.pixelSize: 11; color: Theme.hair }
                    }
                    MouseArea { anchors.fill: parent; z: 2; enabled: root.interactive; cursorShape: Qt.PointingHandCursor
                                onClicked: root.wordClicked() }
                }
            }
        }
        MouseArea {
            id: mouse
            enabled: root.interactive
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: swing.restart()
            onClicked: e => root.clicked(e.button)
        }
    }
}
