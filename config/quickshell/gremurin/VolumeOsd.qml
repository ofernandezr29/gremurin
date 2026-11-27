import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "widgets"

// Volume zipper (widgets/Osd.qml) that pops up at the bottom when the volume changes.
Scope {
    id: root
    property bool shown: false
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    function poke() { shown = true; hide.restart() }
    Connections {
        target: root.audio
        ignoreUnknownSignals: true
        function onVolumeChanged() { root.poke() }
        function onMutedChanged() { root.poke() }
    }
    Timer { id: hide; interval: 1400; onTriggered: root.shown = false }

    PanelWindow {
        visible: root.shown
        anchors.bottom: true
        margins.bottom: 70
        implicitWidth: 300; implicitHeight: 58
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "gremurin-osd"
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region {}
        Osd {
            anchors.fill: parent
            value: root.audio ? root.audio.volume : 0
            muted: root.audio ? root.audio.muted : false
            icon: muted || value <= 0.001 ? "\u{f075f}" : value < 0.5 ? "\u{f0580}" : "\u{f057e}"
        }
    }
}
