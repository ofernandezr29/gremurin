import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "widgets"

// Clock click: the calendar drops down hanging from the hood's drawstrings.
// Esc / click outside closes; ← → or the wheel change month; Home = today.
Scope {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.calOpen || hang.opacity > 0.01
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-cal"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.calOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // where the bar's eyelets are (bar margins 10/6, band geometry from Hood)
        readonly property real cx: 10 + (width - 20 - Theme.shadow) / 2
        readonly property real eyeY: 6 + 18 + 38 + 3.5
        readonly property real cardY: eyeY + 30

        MouseArea { anchors.fill: parent; onClicked: Hub.calOpen = false }

        Item {
            id: hang
            anchors.fill: parent
            opacity: Hub.calOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            property real drop: Hub.calOpen ? 0 : -36
            Behavior on drop { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.2 } }

            // the two cords, from the eyelets down to the card's holes
            Repeater {
                model: [-32, 32]
                Item {
                    required property int modelData
                    x: win.cx + modelData - 3; y: win.eyeY
                    width: 6; height: Math.max(0, win.cardY + hang.drop + 18 - win.eyeY)
                    Rectangle { anchors.fill: parent; radius: 3; color: Theme.ink }
                    Rectangle { anchors.fill: parent; anchors.margins: 1.5; radius: 1.5; color: Theme.cream }
                }
            }
            CalendarCard {
                id: card
                x: win.cx - (width - Theme.shadow - 4) / 2
                y: win.cardY + hang.drop
                today: clock.date
                gigiState: Hub.gigiState
                gigiTitle: Hub.gigiTitle
                gigiStart: Hub.gigiStart
                focus: Hub.calOpen
                onOpenStream: { Hub.calOpen = false; Quickshell.execDetached(["xdg-open", Hub.gigiUrl]) }
                MouseArea { anchors.fill: parent; z: -1 }     // clicks on the card don't close it
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) Hub.calOpen = false
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_PageUp) card.shift(-1)
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_PageDown) card.shift(1)
                    else if (e.key === Qt.Key_Home || e.key === Qt.Key_T) card.goToday()
                    else return
                    e.accepted = true
                }
            }
        }
        Connections {
            target: Hub
            function onCalOpenChanged() { if (Hub.calOpen) card.goToday() }
        }
    }
}
