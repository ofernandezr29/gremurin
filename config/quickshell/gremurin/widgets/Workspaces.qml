import QtQuick
import ".."

// Workspaces as a little zipper sewn on the hood: one tooth per workspace on the dark
// tape (silver = has windows, dim = empty, yellow = urgent) and the slider sitting on the
// active one — it slides over when you switch. Click a tooth to go there, scroll to step.
Item {
    id: root
    // [{id, occupied, active, urgent}]
    property var model: []
    signal activate(int id)
    signal scrolled(int delta)
    readonly property int pitch: 16
    readonly property int activeIndex: {
        for (let i = 0; i < model.length; i++) if (model[i].active) return i
        return -1
    }
    implicitWidth: model.length * pitch + 16 + Theme.shadow
    implicitHeight: 28

    // tape
    Rectangle { x: Theme.shadow; y: 6 + Theme.shadow; width: root.implicitWidth - Theme.shadow; height: 16; radius: 8; color: Theme.ink }
    Rectangle {
        id: tape
        y: 6; width: root.implicitWidth - Theme.shadow; height: 16; radius: 8
        color: Theme.bg2; border.color: Theme.ink; border.width: Theme.stroke
        Rectangle { anchors.fill: parent; anchors.margins: 2.5; radius: 6; color: "transparent"; border.color: Theme.red; border.width: 1.2; opacity: 0.8 }
    }
    // teeth
    Row {
        x: 8; y: 9
        Repeater {
            model: root.model
            Item {
                required property var modelData
                required property int index
                width: root.pitch; height: 10
                Rectangle {
                    anchors.centerIn: parent
                    width: 8; height: modelData.occupied || modelData.urgent ? 10 : 7; radius: 2
                    color: modelData.urgent ? Theme.yellow : modelData.occupied ? Theme.silver : Theme.hair
                    border.color: Theme.ink; border.width: 1.2
                    // interlocking look: alternate teeth sit a bit higher
                    anchors.verticalCenterOffset: index % 2 ? -1 : 1
                    SequentialAnimation on opacity {
                        running: !!modelData.urgent; loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 450 }
                        NumberAnimation { to: 1; duration: 450 }
                    }
                }
                MouseArea {
                    x: 0; y: -9; width: parent.width; height: 28
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(modelData.id)
                }
            }
        }
    }
    // the slider on the active workspace, with its pull tab (orange, red dot like her fang tag)
    Item {
        id: slider
        visible: root.activeIndex >= 0
        width: 20; height: 28
        x: 8 + root.activeIndex * root.pitch + root.pitch / 2 - width / 2
        Behavior on x { SpringAnimation { spring: 4; damping: 0.3 } }
        Rectangle { x: 2; y: 3 + 2; width: 18; height: 18; radius: 5; color: Theme.ink }
        Rectangle {
            id: body
            x: 0; y: 3; width: 18; height: 18; radius: 5
            color: Theme.silver; border.color: Theme.ink; border.width: Theme.stroke
            Rectangle { x: 3; y: 2.5; width: 12; height: 3; radius: 1.5; color: "white"; opacity: 0.7 }
            Rectangle { anchors.centerIn: parent; anchors.verticalCenterOffset: 2; width: 8; height: 8; radius: 4
                        color: Theme.rose; border.color: Theme.ink; border.width: 1.2 }
        }
    }
    WheelHandler { onWheel: e => root.scrolled(e.angleDelta.y > 0 ? 1 : -1) }
}
