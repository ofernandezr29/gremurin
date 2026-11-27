import QtQuick
import Quickshell
import Quickshell.Wayland
import "widgets"

// Full-screen "where ya going?" sheet. Super+Escape or the red-pink power eye.
Scope {
    id: root
    function toggle() { Hub.powerOpen = !Hub.powerOpen }
    function act(key) {
        Hub.powerOpen = false
        const cmds = {
            lock: "loginctl lock-session",
            suspend: "systemctl suspend",
            logout: "hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit",
            reboot: "systemctl reboot",
            shutdown: "systemctl poweroff"
        }
        // leaving the session: zip the hood shut first (Curtain.qml), the command runs after
        const telon = { suspend: "nap", logout: "out", reboot: "brb", shutdown: "bye" }
        if (telon[key]) Hub.telon(telon[key], cmds[key])
        else Quickshell.execDetached(["sh", "-c", cmds[key]])
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: Hub.powerOpen
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "gremurin-power"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle { anchors.fill: parent; color: Theme.bg0; opacity: 0.72 }
            MouseArea { anchors.fill: parent; onClicked: Hub.powerOpen = false }

            PowerCard {
                id: card
                anchors.centerIn: parent
                focus: true
                onChosen: k => root.act(k)
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape) Hub.powerOpen = false
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) card.selected = (card.selected + 4) % 5
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) card.selected = (card.selected + 1) % 5
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
                        root.act(card.entries[card.selected].key)
                }
                MouseArea { anchors.fill: parent; z: -1 }   // clicks on the card don't close it
            }
        }
    }
}
