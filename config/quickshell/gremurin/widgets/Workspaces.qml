import QtQuick
import ".."

// Workspaces in a sewn-on pocket of the hood. Empty = hollow ring,
// occupied = brown dot, active = red-pink "eye" capsule.
Pocket {
    id: root
    // [{id, occupied, active, urgent}]
    property var model: []
    signal activate(int id)
    padding: 9

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Repeater {
            model: root.model
            Item {
                required property var modelData
                width: modelData.active ? 30 : 14; height: 14
                Behavior on width { SpringAnimation { spring: 5; damping: 0.25 } }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width; height: modelData.active ? 14 : (modelData.occupied ? 11 : 10)
                    radius: height / 2
                    color: modelData.urgent ? Theme.yellow
                         : modelData.active ? Theme.rose
                         : modelData.occupied ? Theme.hair : "transparent"
                    border.color: modelData.active || modelData.occupied ? Theme.ink : Theme.hair
                    border.width: modelData.active ? 2 : 1.5
                    // eye sparkle on the active one
                    Rectangle {
                        visible: modelData.active
                        x: parent.width - 11; y: 3
                        width: 4; height: 4; radius: 2; color: "white"
                    }
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -3
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(modelData.id)
                }
            }
        }
    }
}
