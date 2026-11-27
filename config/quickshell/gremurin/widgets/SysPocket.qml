import QtQuick
import ".."

// A cream patch with little "thread spool" gauges: cpu, ram and the two
// disks. Each gauge is a small stitched tube that fills from the bottom
// (red-pink when it's almost full). Hover swaps the % for real amounts.
Pocket {
    id: root
    // [{icon, value (0..1), label, detail}]
    property var items: []
    tone: Theme.cream
    clickable: true
    padding: 9

    Row {
        spacing: 9
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.items
            Row {
                required property var modelData
                required property int index
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                readonly property bool hot: modelData.value >= 0.85
                Ico { text: modelData.icon; font.pixelSize: 13; color: hot ? Theme.rose : Theme.ink }
                // the gauge
                Rectangle {
                    width: 6; height: 16; radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.bg2
                    border.color: Theme.ink; border.width: 1.2
                    clip: true
                    Rectangle {
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 1.5
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 3; radius: 1.5
                        height: Math.max(1.5, (parent.height - 3) * Math.min(1, Math.max(0, modelData.value)))
                        color: hot ? Theme.rose : Theme.orange
                        Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    }
                }
                Txt {
                    text: root.hovered ? modelData.detail : modelData.label
                    font.pixelSize: 12
                    color: hot ? Theme.rose : Theme.ink
                }
            }
        }
    }
}
