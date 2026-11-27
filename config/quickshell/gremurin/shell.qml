//@ pragma UseQApplication
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
import QtQuick
import Quickshell
import Quickshell.Io

// Gremurin shell — a Gigi Murin desktop for Hyprland.
//   qs -c gremurin
// IPC:  qs -c gremurin ipc call power toggle
//       qs -c gremurin ipc call keys toggle
//       qs -c gremurin ipc call cal toggle
//       qs -c gremurin ipc call notifs toggle | dnd
//       qs -c gremurin ipc call osd volume
//       qs -c gremurin ipc call screens open   (also pops up on its own when a screen is plugged in)
//       qs -c gremurin ipc call clip toggle      (clipboard history, Super+C)
//       qs -c gremurin ipc call oshi toggle      (oshi tv: hololive streams, Super+O)
//       qs -c gremurin ipc call rec toggle       (screen recorder: choose / stop, Super+Alt+S)
//       qs -c gremurin ipc call telon hola     (the hood unzipping, as at login; "test bye|brb|out|nap" zips it and reopens; lock/back: grem-lock)
ShellRoot {
    id: shell

    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }

    Notifications {}
    PowerMenu {}
    CheatSheet {}
    Calendar {}
    Wifi {}
    BtPanel {}
    Screens {}
    VolumeOsd { id: osd }
    Curtain {}
    Clipboard {}
    Recorder {}
    OshiTV {}
    WorkspaceOsd {}
    Desk {}
    Focus {}
    GameMode {}
    Lock {}
    // touch the singleton so the notification server starts right away
    Component.onCompleted: Hub.dnd = false

    IpcHandler {
        target: "power"
        function toggle(): void { Hub.powerOpen = !Hub.powerOpen }
        function open(): void { Hub.powerOpen = true }
    }
    IpcHandler {
        target: "notifs"
        function toggle(): void { Hub.centerOpen = !Hub.centerOpen }
        function dnd(): void { Hub.dnd = !Hub.dnd }
        function clear(): void { Hub.clearAll() }
        // fake pop-ups, handy for screenshots / theme tweaking
        function demo(): void {
            const mk = (app, summary, body, urgency) => ({ appName: app, summary: summary, body: body, urgency: urgency,
                                                          appIcon: "", image: "", actions: [], expireTimeout: 600000 })
            const a = mk("grem camera", "snap!", "saved to Pictures/Screenshots/grem-1018.png", 0)
            const b = mk("discord", "gremurin guild", "<b>grem#1018</b>: she broke the stream again lmao", 0)
            const c = mk("battery", "feed me", "battery at 9% — plug the gremlin in", 2)
            Hub.history = [c, b, a, ...Hub.history]
            Hub.popups = [c, b, a]
        }
    }
    IpcHandler {
        target: "clip"
        function toggle(): void { Hub.clipOpen = !Hub.clipOpen }
    }
    IpcHandler {
        target: "bt"
        function toggle(): void { Hub.btOpen = !Hub.btOpen }
    }
    IpcHandler {
        target: "wifi"
        function toggle(): void { Hub.wifiOpen = !Hub.wifiOpen }
    }
    IpcHandler {
        target: "cal"
        function toggle(): void { Hub.calOpen = !Hub.calOpen }
    }
    IpcHandler {
        target: "keys"
        function toggle(): void { Hub.keysOpen = !Hub.keysOpen }
    }
    IpcHandler {
        target: "osd"
        function volume(): void { osd.poke() }
    }
}
