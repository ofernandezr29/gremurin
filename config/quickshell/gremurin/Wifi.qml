import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking
import "widgets"

// Wi-Fi pin click: a card under the right side of the bar with the networks
// around (NetworkManager through Quickshell.Networking). Esc / click outside closes.
Scope {
    id: root
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDev: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    property string failName: ""
    property string failText: ""

    function secure(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe }
    // one row per network name (the strongest access point), connected first, then saved, then by signal
    readonly property var rows: {
        if (!wifiDev) return []
        const best = {}
        for (const n of wifiDev.networks.values) {
            if (!n.name) continue
            const b = best[n.name]
            if (!b || n.connected || (!b.connected && n.signalStrength > b.signalStrength)) best[n.name] = n
        }
        return Object.values(best).map(n => ({
            name: n.name, signal: n.signalStrength, secure: root.secure(n), known: n.known,
            connected: n.connected, busy: n.stateChanging && !n.connected, ref: n
        })).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signal - a.signal))
    }

    function failMessage(reason) {
        if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout)
            return "contraseña incorrecta"
        if (reason === ConnectionFailReason.WifiNetworkLost) return "la red ya no está"
        return "no se pudo conectar"
    }
    Instantiator {
        model: root.wifiDev ? root.wifiDev.networks : []
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason) { root.failName = modelData.name; root.failText = root.failMessage(reason) }
            function onConnectedChanged() { if (modelData.connected && root.failName === modelData.name) root.failName = "" }
        }
    }

    // scan only while the card is open
    Binding { target: root.wifiDev; property: "scannerEnabled"; value: Hub.wifiOpen; when: root.wifiDev !== null }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? Quickshell.screens[0]
        visible: Hub.wifiOpen || box.opacity > 0.01
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "gremurin-wifi"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Hub.wifiOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: Hub.wifiOpen = false }

        Item {
            id: box
            anchors.fill: parent
            opacity: Hub.wifiOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 130 } }
            WifiCard {
                id: card
                x: Math.min(win.width - width - 14, Hub.wifiAnchorX - width / 2)
                y: 6 + 18 + 38 + 7 + 12 + (Hub.wifiOpen ? 0 : -14)
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                focus: Hub.wifiOpen
                hasWifi: root.wifiDev !== null
                wifiOn: Networking.wifiEnabled
                scanning: root.wifiDev ? root.wifiDev.scannerEnabled : false
                wiredName: root.wiredDev ? root.wiredDev.name : ""
                networks: root.rows
                failName: root.failName
                failText: root.failText
                onToggleWifi: on => Networking.wifiEnabled = on
                onConnectTo: n => { root.failName = ""; n.connect() }
                onConnectWithPassword: (n, p) => { root.failName = ""; n.connectWithPsk(p) }
                onDisconnectFrom: n => n.disconnect()
                onForget: n => n.forget()
                onRescan: { if (root.wifiDev) { root.wifiDev.scannerEnabled = false; root.wifiDev.scannerEnabled = true } }
                onOpenSettings: { Hub.wifiOpen = false; Quickshell.execDetached(["sh", "-c", "nm-connection-editor || kitty --class gremurin-float -e nmtui"]) }
                MouseArea { anchors.fill: parent; z: -1 }
                Keys.onPressed: e => { if (e.key === Qt.Key_Escape) { Hub.wifiOpen = false; e.accepted = true } }
            }
        }
        Connections {
            target: Hub
            function onWifiOpenChanged() { if (Hub.wifiOpen) { card.expanded = ""; root.failName = "" } }
        }
    }
}
