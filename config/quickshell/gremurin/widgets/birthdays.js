.pragma library
// Birthdays and oshi marks of the active hololive talents (JP, ID, EN, DEV_IS),
// copied from each talent's page on hololive.wiki on 2026-11-12. [month, day, name, mark]
var list = [
    // JP gen 0
    [5, 15, "Tokino Sora", "🐻💿"], [5, 23, "Roboco", "🤖"], [7, 1, "AZKi", "⚒️"],
    [3, 5, "Sakura Miko", "🌸"], [3, 22, "Hoshimachi Suisei", "☄️"],
    // gen 1
    [10, 5, "Shirakami Fubuki", "🌽"], [7, 22, "Natsuiro Matsuri", "🏮"], [2, 17, "Aki Rosenthal", "🍎"],
    [8, 10, "Akai Haato", "❤️‍🔥"],
    // gen 2
    [12, 13, "Nakiri Ayame", "😈"], [2, 14, "Yuzuki Choco", "💋"], [7, 2, "Oozora Subaru", "🚑"],
    // gamers
    [8, 20, "Ookami Mio", "🌲"], [2, 22, "Nekomata Okayu", "🍙"], [10, 1, "Inugami Korone", "🥐"],
    // gen 3
    [1, 12, "Usada Pekora", "👯‍♀️"], [4, 2, "Shiranui Flare", "🔥"], [11, 24, "Shirogane Noel", "⚔️"],
    [7, 30, "Houshou Marine", "🏴‍☠️"],
    // gen 4
    [6, 6, "Tsunomaki Watame", "🐏"], [8, 8, "Tokoyami Towa", "👾"], [10, 10, "Himemori Luna", "🍬"],
    // gen 5
    [11, 15, "Yukihana Lamy", "☃️"], [3, 2, "Momosuzu Nene", "🍑🥟"], [9, 8, "Shishiro Botan", "♌"],
    [1, 30, "Omaru Polka", "🎪"],
    // holoX
    [5, 25, "La+ Darknesss", "🛸💜"], [6, 11, "Takane Lui", "🥀"], [3, 15, "Hakui Koyori", "🧪"],
    [5, 18, "Sakamata Chloe", "🎣"], [6, 18, "Kazama Iroha", "🍃"],
    // ASOBI★MAWARI-TAI!
    [4, 16, "Achichi Mela", "🧯"], [6, 13, "Sorashina Sopia", "📡"], [6, 28, "Suzuna Tsuzuri", "🐐💌"],
    [5, 8, "Hyakuto Kyoko", "👮📢"],
    // ID
    [1, 15, "Ayunda Risu", "🐿️"], [2, 15, "Moona Hoshinova", "🔮"], [7, 15, "Airani Iofifteen", "🎨"],
    [10, 13, "Kureiji Ollie", "🧟‍♀️"], [3, 12, "Anya Melfissa", "🍂"], [9, 9, "Pavolia Reine", "🦚"],
    [11, 7, "Vestia Zeta", "📜"], [8, 30, "Kaela Kovalskia", "🔨"], [12, 12, "Kobo Kanaeru", "☔"],
    // EN Myth
    [4, 4, "Mori Calliope", "💀"], [7, 6, "Takanashi Kiara", "🐔"], [5, 20, "Ninomae Ina'nis", "🐙"],
    [1, 6, "Watson Amelia", "🔎"],
    // Promise
    [3, 7, "IRyS", "💎"], [3, 14, "Ouro Kronii", "⏳"], [2, 29, "Hakos Baelz", "🎲"],
    // Advent
    [5, 2, "Shiori Novella", "👁️‍🗨️"], [4, 14, "Koseki Bijou", "🗿"], [11, 21, "Nerissa Ravencroft", "🎼"],
    [2, 1, "Fuwawa Abyssgard", "🐾💙"], [2, 2, "Mococo Abyssgard", "🐾🩷"],
    // Justice
    [4, 25, "Elizabeth Rose Bloodflame", "💄"], [10, 18, "Gigi Murin", "👧"], [11, 11, "Cecilia Immergreen", "🍵"],
    [5, 11, "Raora Panthera", "🐱"],
    // DEV_IS ReGLOSS
    [4, 20, "Otonose Kanade", "🎹✨"], [5, 12, "Ichijou Ririka", "🌃"], [2, 4, "Juufuutei Raden", "🐚"],
    [6, 7, "Todoroki Hajime", "🐧⚡"],
    // FLOW GLOW
    [5, 29, "Isaki Riona", "🎤👑"], [7, 25, "Koganei Niko", "☺️🐅"], [6, 16, "Mizumiya Su", "💬🔁💙"],
    [7, 8, "Rindo Chihaya", "🎧🔧"], [8, 27, "Kikirara Vivi", "💅✨"]
]

// [{name, mark}] for a date (Baelz's 29 Feb shows on the 28th in non-leap years)
function on(d) {
    var m = d.getMonth() + 1, day = d.getDate(), out = []
    var leap = (d.getFullYear() % 4 === 0 && d.getFullYear() % 100 !== 0) || d.getFullYear() % 400 === 0
    for (var i = 0; i < list.length; i++) {
        var b = list[i]
        if (b[0] === m && (b[1] === day || (!leap && b[0] === 2 && b[1] === 29 && day === 28)))
            out.push({ name: b[2], mark: b[3] })
    }
    return out
}

// the next birthday from `today` (inclusive): {name, mark, date, days}
function next(today) {
    var t0 = new Date(today.getFullYear(), today.getMonth(), today.getDate())
    for (var k = 0; k < 370; k++) {
        var d = new Date(t0.getFullYear(), t0.getMonth(), t0.getDate() + k)
        var b = on(d)
        if (b.length) return { people: b, date: d, days: k }
    }
    return null
}

// split into code points by hand (Array.from on strings splits surrogate pairs in Qt's JS engine)
function cpsOf(str) {
    var out = []
    for (var i = 0; i < str.length; i++) {
        var c = str.charCodeAt(i)
        if (c >= 0xD800 && c <= 0xDBFF && i + 1 < str.length) { out.push(str.substr(i, 2)); i++ }
        else out.push(str.charAt(i))
    }
    return out
}
function cp(ch) {
    var c = ch.charCodeAt(0)
    return ch.length === 2 ? (c - 0xD800) * 0x400 + (ch.charCodeAt(1) - 0xDC00) + 0x10000 : c
}

// first emoji of a mark, keeping ZWJ sequences (❤️‍🔥, 🏴‍☠️) and variation selectors together
function first(mark) {
    var cps = cpsOf(mark), out = cps.length ? cps[0] : ""
    for (var i = 1; i < cps.length; i++) {
        var c = cp(cps[i])
        if (c === 0xFE0F) { out += cps[i]; continue }
        if (c === 0x200D && i + 1 < cps.length) { out += cps[i] + cps[i + 1]; i++; continue }
        break
    }
    // force emoji presentation: without VS16 Qt sometimes draws a flat black glyph
    if (out.length === 1 && out.indexOf("\uFE0F") < 0) out += "\uFE0F"
    return out
}

// the whole mark with emoji presentation forced on each symbol
function color(mark) {
    var cps = cpsOf(mark), out = ""
    for (var i = 0; i < cps.length; i++) {
        out += cps[i]
        var c = cp(cps[i]), nx = i + 1 < cps.length ? cp(cps[i + 1]) : 0
        if (c !== 0x200D && c !== 0xFE0F && nx !== 0xFE0F && nx !== 0x200D && c > 0x2000 && c < 0x10000) out += "\uFE0F"
    }
    return out
}
