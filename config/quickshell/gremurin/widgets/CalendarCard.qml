import QtQuick
import ".."
import "birthdays.js" as Bd

// The calendar card that hangs from the hoodie's drawstrings. Data-only so
// it can be rendered offscreen. Monday first, Spanish names, ISO weeks,
// today as the red-pink "eye", Gigi's next stream marked with a red dot,
// every hololive birthday with the talent's oshi mark (birthdays.js) and
// 18 Oct (Gigi's birthday) with her tiny head. Hood look (2026-11-26): orange
// band with the silver zipper + jagged teeth, the active window's orange edge
// with the red lining, hard ink shadow, X tape patch stuck on the corner.
Item {
    id: root
    property var today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()          // 0..11 being shown
    property string gigiState: "none"
    property string gigiTitle: ""
    property real gigiStart: 0
    property var hoverDate: null
    signal closeRequested()
    signal openStream()

    readonly property var loc: Qt.locale("es_ES")
    readonly property var dayLetters: ["L", "M", "X", "J", "V", "S", "D"]
    readonly property bool isThisMonth: year === today.getFullYear() && month === today.getMonth()
    readonly property var streamDate: gigiStart > 0 ? new Date(gigiStart * 1000) : null

    function shift(n) {
        let m = month + n, y = year
        while (m < 0) { m += 12; y-- }
        while (m > 11) { m -= 12; y++ }
        month = m; year = y
    }
    function goToday() { year = today.getFullYear(); month = today.getMonth() }
    function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        const day = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - day)
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
        return Math.ceil(((t - y0) / 86400000 + 1) / 7)
    }
    function sameDay(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }
    // 6 weeks × 7 days starting on the Monday before the 1st
    readonly property var cells: {
        const first = new Date(year, month, 1)
        const off = (first.getDay() + 6) % 7
        const out = []
        for (let i = 0; i < 42; i++) out.push(new Date(year, month, 1 - off + i))
        return out
    }
    readonly property string streamLine: {
        if (gigiState === "live") return "Gigi está en directo ahora"
        if (gigiState !== "upcoming" || !streamDate) return ""
        const tomorrow = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1)
        const when = sameDay(streamDate, today) ? "hoy" : sameDay(streamDate, tomorrow) ? "mañana"
                   : loc.dayName(streamDate.getDay(), Locale.LongFormat) + " " + streamDate.getDate()
        return "directo de Gigi: " + when + " a las " + Qt.formatTime(streamDate, "HH:mm")
    }

    // the birthday line: the hovered day's, else today's, else the next one
    readonly property string bdayLine: {
        const fmtDay = d => d.getDate() + " " + loc.standaloneMonthName(d.getMonth(), Locale.ShortFormat).replace(".", "")
        const names = ps => ps.map(p => p.name + " " + Bd.color(p.mark)).join(" · ")
        if (hoverDate) {
            const h = Bd.on(hoverDate)
            if (h.length) return "cumple de " + names(h) + " · " + fmtDay(hoverDate)
        }
        const t = Bd.on(today)
        if (t.length) return "¡hoy es el cumple de " + names(t) + "!"
        const n = Bd.next(new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1))
        if (!n) return ""
        const days = n.days + 1
        return "próximo: " + names(n.people) + " · " + fmtDay(n.date) + (days === 1 ? " (mañana)" : " (en " + days + " días)")
    }

    readonly property int cell: 38
    implicitWidth: 7 * cell + 30 + 36 + Theme.shadow + 4
    implicitHeight: card.height + Theme.shadow

    // hard shadow + card
    Rectangle { x: 7; y: 7; width: card.width; height: card.height; radius: 22; color: Theme.ink }
    Rectangle {
        id: card
        width: root.implicitWidth - Theme.shadow - 4
        height: header.height + 26 + body.implicitHeight + 16
        radius: 22
        color: Theme.bg1
        border.color: Theme.ink; border.width: Theme.stroke
        clip: true

        // header: a strip of hoodie fabric with its stitch and the punched holes for the cords
        Item {
            id: header
            width: parent.width; height: 74
            // rounded on top (the card's clip doesn't round corners), square at the bottom
            Rectangle { width: parent.width; height: parent.height; radius: 22; color: Theme.orange }
            Rectangle { y: 30; width: parent.width; height: parent.height - 30; color: Theme.orange }
            // the hood's edge: silver zipper with the jagged teeth hanging into the card
            HoodHem { y: parent.height; width: parent.width; height: 20; z: 3 }
            Row {
                x: 22; y: 7; spacing: 6
                Repeater { model: Math.max(0, Math.floor((header.width - 44) / 10))
                           Rectangle { width: 5; height: 1.4; radius: 1; color: Theme.ink; opacity: 0.35 } }
            }
            // holes for the drawstrings
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    x: header.width / 2 + (index === 0 ? -32 : 32) - 6; y: 12
                    width: 12; height: 12; radius: 6
                    color: Theme.silver; border.color: Theme.ink; border.width: 1.6
                    Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: Theme.bg0 }
                }
            }
            // month · year (click = back to today)
            Column {
                id: monthTitle
                x: 22; y: 22
                spacing: -4
                Text {
                    text: root.cap(root.loc.standaloneMonthName(root.month, Locale.LongFormat))
                    color: Theme.ink; font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Black
                }
                Text {
                    text: root.year + (root.isThisMonth ? "" : "  ·  volver a hoy")
                    color: Theme.hair; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                }
            }
            MouseArea { x: monthTitle.x; y: monthTitle.y; width: monthTitle.width; height: monthTitle.height
                        cursorShape: Qt.PointingHandCursor; onClicked: root.goToday() }
            // ‹ › as little pins
            Row {
                anchors.right: parent.right; anchors.rightMargin: 18
                y: 30; spacing: 8
                Repeater {
                    model: [-1, 1]
                    Item {
                        required property int modelData
                        width: 30; height: 30
                        Rectangle { x: 3; y: 3; width: 27; height: 27; radius: 13.5; color: Theme.ink }
                        Rectangle {
                            width: 27; height: 27; radius: 13.5
                            y: am.containsMouse ? -1 : 0
                            color: am.containsMouse ? Theme.yellow : Theme.bg1
                            border.color: Theme.ink; border.width: Theme.stroke
                            Ico { anchors.centerIn: parent; text: modelData < 0 ? "\u{f0141}" : "\u{f0142}"
                                  color: am.containsMouse ? Theme.ink : Theme.cream; font.pixelSize: 16 }
                        }
                        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.shift(modelData) }
                    }
                }
            }
        }

        Column {
            id: body
            x: 18; y: header.height + 26
            width: parent.width - 36
            spacing: 4

            // weekday letters
            Row {
                x: 30
                Repeater {
                    model: root.dayLetters
                    Text {
                        required property string modelData
                        required property int index
                        width: root.cell; horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index >= 5 ? Theme.pink : Theme.muted
                        font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Black
                    }
                }
            }
            // weeks
            Repeater {
                model: 6
                Row {
                    id: week
                    required property int index
                    readonly property var days: root.cells.slice(index * 7, index * 7 + 7)
                    // ISO week number
                    Text {
                        width: 30; height: root.cell
                        verticalAlignment: Text.AlignVCenter
                        text: root.isoWeek(week.days[0])
                        color: Theme.hair; font.family: Theme.font; font.pixelSize: 10; font.weight: Font.Bold
                    }
                    Repeater {
                        model: week.days
                        Item {
                            id: dc
                            required property var modelData
                            required property int index
                            width: root.cell; height: root.cell
                            readonly property bool inMonth: modelData.getMonth() === root.month
                            readonly property bool isToday: root.sameDay(modelData, root.today)
                            readonly property bool weekend: index >= 5
                            readonly property bool gigiDay: modelData.getMonth() === 9 && modelData.getDate() === 18
                            readonly property var bdays: Bd.on(modelData)
                            readonly property bool stream: root.sameDay(modelData, root.streamDate)
                                                           && (root.gigiState === "upcoming" || root.gigiState === "live")

                            // today: the red-pink eye with its sparkle (hard shadow like everything else)
                            Rectangle {
                                visible: dc.isToday
                                x: 4; y: 4; width: parent.width - 6; height: parent.height - 6; radius: width / 2
                                color: Theme.ink
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 6; height: width; radius: width / 2
                                color: dc.isToday ? Theme.rose : dm.containsMouse && dc.inMonth ? Theme.bg2 : "transparent"
                                border.color: dc.isToday ? Theme.ink : "transparent"; border.width: Theme.stroke
                                Rectangle { visible: dc.isToday; x: parent.width - 12; y: 6; width: 5; height: 5; radius: 2.5; color: "white" }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: dc.modelData.getDate()
                                color: dc.isToday ? Theme.cream : !dc.inMonth ? Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.35)
                                     : dc.weekend ? Theme.pink : Theme.cream
                                font.family: Theme.font; font.pixelSize: 15; font.weight: dc.isToday ? Font.Black : Font.Bold
                            }
                            // birthdays: the oshi mark in the corner (Gigi's day gets the grem instead)
                            Text {
                                visible: dc.bdays.length > 0 && !dc.gigiDay
                                x: parent.width - 17; y: -5
                                text: dc.bdays.length ? Bd.first(dc.bdays[0].mark) : ""
                                font.family: "Noto Color Emoji"; font.pixelSize: 13
                                opacity: dc.inMonth ? 1 : 0.35
                            }
                            // gigi day: her tiny head peeking at the corner
                            Image {
                                visible: dc.gigiDay
                                x: parent.width - 18; y: -4; width: 22; height: 15
                                source: Qt.resolvedUrl("gigi-head.png"); fillMode: Image.PreserveAspectFit; mipmap: true
                            }
                            // Gigi's next stream: the on-air dot
                            Rectangle {
                                visible: dc.stream
                                anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 7; z: 2
                                width: 7; height: 7; radius: 3.5
                                color: "#ff2f55"; border.color: Theme.ink; border.width: 1.2
                            }
                            MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true
                                        onContainsMouseChanged: root.hoverDate = containsMouse ? dc.modelData
                                                                : (root.sameDay(root.hoverDate, dc.modelData) ? null : root.hoverDate)
                                        onClicked: if (!dc.inMonth) { root.year = dc.modelData.getFullYear(); root.month = dc.modelData.getMonth() } }
                        }
                    }
                }
            }

            // footer: the full date, and Gigi's next stream when there's one
            Row {
                spacing: 5
                Repeater { model: Math.max(0, Math.floor(body.width / 11))
                           Rectangle { width: 6; height: 1.6; radius: 1; color: Theme.hair } }
            }
            Item { width: 1; height: 4 }
            Row {
                spacing: 10
                Text {
                    text: Qt.formatTime(root.today, "HH:mm")
                    color: Theme.yellow; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Black
                    anchors.verticalCenter: parent.verticalCenter
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: root.cap(root.loc.dayName(root.today.getDay(), Locale.LongFormat)) + ", " + root.today.getDate()
                              + " de " + root.loc.standaloneMonthName(root.today.getMonth(), Locale.LongFormat)
                        color: Theme.cream; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                    }
                    Text {
                        readonly property int doy: Math.round((new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())
                                                               - new Date(root.today.getFullYear(), 0, 1)) / 86400000) + 1
                        text: "semana " + root.isoWeek(root.today) + " · día " + doy + " del año"
                        color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                    }
                }
            }
            // birthday line
            Item {
                visible: root.bdayLine.length > 0
                width: parent.width; height: 26
                Row {
                    x: 10; spacing: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "🎂"; font.family: "Noto Color Emoji"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        width: body.width - 40; elide: Text.ElideRight
                        text: root.bdayLine
                        color: root.hoverDate && Bd.on(root.hoverDate).length ? Theme.yellow : Theme.cream
                        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    }
                }
            }
            // stream line (click → open it)
            Item {
                visible: root.streamLine.length > 0
                width: parent.width; height: 30
                Rectangle {
                    anchors.fill: parent; radius: 10
                    color: sm.containsMouse ? Theme.bg2 : "transparent"
                    border.color: sm.containsMouse ? Theme.red : Theme.hair; border.width: 1.5
                }
                Row {
                    x: 10; spacing: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle { width: 9; height: 9; radius: 4.5; color: "#ff2f55"; border.color: Theme.ink; border.width: 1.2
                                anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        width: body.width - 40; elide: Text.ElideRight
                        text: root.streamLine + (root.gigiTitle ? "  ·  " + root.gigiTitle : "")
                        color: Theme.cream; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                    }
                }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.openStream() }
            }
        }
    }

    // the active window's edge on top of everything: orange, with the red lining inside
    Rectangle { width: card.width; height: card.height; radius: 22; color: "transparent"
                border.color: Theme.orange; border.width: 3 }
    Rectangle { x: 3; y: header.height + 18; width: card.width - 6; height: card.height - header.height - 21
                radius: 19; color: "transparent"; border.color: Theme.red; border.width: 2; opacity: 0.9 }
    // the X tape patch stuck over the top-right corner
    XTape { x: card.width - 50; y: -14; width: 64; height: 36; rotation: 14 }

    // wheel = change month
    WheelHandler { onWheel: e => root.shift(e.angleDelta.y > 0 ? -1 : 1) }
}
