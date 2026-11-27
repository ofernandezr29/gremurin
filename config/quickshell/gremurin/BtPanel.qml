import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import "widgets"

// Bluetooth pin click: a card under the bar with your devices (and the ones
// around while searching). Pairing here works for "just works" devices
// (most headphones, speakers, mice); ones that ask for a code → Diente.
Scope {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    property var pending: ({})          // address → true while we pair it (then trust + connect)
    property string failName: ""

    readonly property var rows: {
        if (!adapter) return []
        return adapter.devices.values
            .filter(d => d.paired || d.connected || (d.deviceName && d.deviceName.length > 0))
            .map(d => ({
                name: d.name || d.deviceName || d.address, icon: d.icon, connected: d.connected,
                paired: d.paired || d.bonded, busy: d.pairing || d.state === BluetoothDeviceState.Connecting
                                                    || d.state === BluetoothDeviceState.Disconnecting,
                battery: d.batteryAvailable ? d.battery : -1, ref: d
            }))
            .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    }

    function activate(d) {
        failName = ""
        if (d.connected) d.disconnect()
        else if (d.paired || d.bonded) d.connect()
        else {
            const p = Object.assign({}, pending); p[d.address] = true; pending = p
            d.pair()
        }
    }
    Instantiator {
        model: root.adapter ? root.adapter.devices : []
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPairedChanged() {
                if (modelData.paired && root.pending[modelData.address]) {
                    const p = Object.assign({}, root.pending); delete p[modelData.address]; root.pending = p
                    modelData.trusted = true          // reconnects by itself next time, like Diente does
                    modelData.connect()
                }
            }
            function onPairingChanged() {
                if (!modelData.pairing && !modelData.paired && root.pending[modelData.address]) {
                    const p = Object.assign({}, root.pending); delete p[modelData.address]; root.pending = p
                    root.failName = modelData.name || modelData.deviceName
                }
            }
        }
    }
    // stop searching when the card closes
    Connections {
        target: Hub
        function onBtOpenChanged() {
            if (!Hub.btOpen && root.adapter && root.adapter.discovering) root.adapter.discovering = false
            if (Hub.btOpen) { card.expanded = ""; root.failName = "" }
        }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.btOpen || box.opacity > 0.01
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-bt"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.btOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: Hub.btOpen = false }
        Item {
            id: box
            anchors.fill: parent
            opacity: Hub.btOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 130 } }
            BluetoothCard {
                id: card
                x: Math.min(win.width - width - 14, Hub.btAnchorX - width / 2)
                y: 6 + 18 + 38 + 7 + 12 + (Hub.btOpen ? 0 : -14)
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                focus: Hub.btOpen
                hasAdapter: root.adapter !== null
                on: root.adapter ? root.adapter.enabled : false
                scanning: root.adapter ? root.adapter.discovering : false
                adapterName: root.adapter ? root.adapter.name : ""
                devices: root.rows
                failName: root.failName
                onToggle: v => { if (root.adapter) root.adapter.enabled = v }
                onScan: v => { if (root.adapter) root.adapter.discovering = v }
                onActivate: d => root.activate(d)
                onDisconnectDev: d => d.disconnect()
                onForget: d => d.forget()
                onOpenDiente: { Hub.btOpen = false; Quickshell.execDetached(["sh", "-c", "$HOME/Proyectos/diente/diente.sh"]) }
                MouseArea { anchors.fill: parent; z: -1 }
                Keys.onPressed: e => { if (e.key === Qt.Key_Escape) { Hub.btOpen = false; e.accepted = true } }
            }
        }
    }
}
