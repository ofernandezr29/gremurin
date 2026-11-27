// letras · romaji: Japanese → Hepburn-ish romaji (the way lyric sites write it).
// kuromoji gives the tokens and readings; this file turns readings into latin,
// fixes particles (は→wa, へ→e, を→wo) and glues verb endings back together
// ("tabe ta" → "tabeta", "nai te" → "naite").
(function (root) {
    const BASE = {
        あ: "a", い: "i", う: "u", え: "e", お: "o",
        か: "ka", き: "ki", く: "ku", け: "ke", こ: "ko",
        が: "ga", ぎ: "gi", ぐ: "gu", げ: "ge", ご: "go",
        さ: "sa", し: "shi", す: "su", せ: "se", そ: "so",
        ざ: "za", じ: "ji", ず: "zu", ぜ: "ze", ぞ: "zo",
        た: "ta", ち: "chi", つ: "tsu", て: "te", と: "to",
        だ: "da", ぢ: "ji", づ: "zu", で: "de", ど: "do",
        な: "na", に: "ni", ぬ: "nu", ね: "ne", の: "no",
        は: "ha", ひ: "hi", ふ: "fu", へ: "he", ほ: "ho",
        ば: "ba", び: "bi", ぶ: "bu", べ: "be", ぼ: "bo",
        ぱ: "pa", ぴ: "pi", ぷ: "pu", ぺ: "pe", ぽ: "po",
        ま: "ma", み: "mi", む: "mu", め: "me", も: "mo",
        や: "ya", ゆ: "yu", よ: "yo",
        ら: "ra", り: "ri", る: "ru", れ: "re", ろ: "ro",
        わ: "wa", ゐ: "i", ゑ: "e", を: "wo", ん: "n", ゔ: "vu",
        ぁ: "a", ぃ: "i", ぅ: "u", ぇ: "e", ぉ: "o",
        ゃ: "ya", ゅ: "yu", ょ: "yo", ゎ: "wa", ゕ: "ka", ゖ: "ke",
    };
    const PAIRS = {};
    const yoon = { き: "ky", ぎ: "gy", し: "sh", じ: "j", ち: "ch", ぢ: "j", に: "ny", ひ: "hy", び: "by", ぴ: "py", み: "my", り: "ry" };
    for (const [k, c] of Object.entries(yoon)) {
        const sh = c.endsWith("h") || c === "j";
        PAIRS[k + "ゃ"] = c + "a";
        PAIRS[k + "ゅ"] = c + "u";
        PAIRS[k + "ょ"] = c + "o";
        if (sh) PAIRS[k + "ぇ"] = c + "e";
    }
    Object.assign(PAIRS, {
        ふぁ: "fa", ふぃ: "fi", ふぇ: "fe", ふぉ: "fo", ふゅ: "fyu",
        てぃ: "ti", でぃ: "di", とぅ: "tu", どぅ: "du", てゅ: "tyu", でゅ: "dyu",
        うぃ: "wi", うぇ: "we", うぉ: "wo", いぇ: "ye",
        ゔぁ: "va", ゔぃ: "vi", ゔぇ: "ve", ゔぉ: "vo",
        つぁ: "tsa", つぃ: "tsi", つぇ: "tse", つぉ: "tso",
        くぁ: "kwa", ぐぁ: "gwa", すぃ: "si", ずぃ: "zi",
    });
    const PUNCT = {
        "、": ",", "。": ".", "！": "!", "？": "?", "「": "\"", "」": "\"", "『": "\"", "』": "\"",
        "（": "(", "）": ")", "・": " ", "…": "…", "～": "~", "〜": "~", "　": " ", "♪": "♪",
        "【": "[", "】": "]", "：": ":", "；": ";",
    };
    const OPEN_S = /^[「『（(【\[“〈《]+$/, CLOSE_S = /^[」』）)】\]”〉》]+$/;

    const KANA_RE = /[ぁ-ゖァ-ヺー]/;
    const JA_RE = /[ぁ-ゖァ-ヺ一-鿿々]/;

    const toHira = (s) => s.replace(/[ァ-ヶ]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0x60));

    function kana(str) {
        const s = toHira(str);
        let out = "", sokuon = false;
        for (let i = 0; i < s.length; i++) {
            const c = s[i];
            if (c === "っ") { sokuon = true; continue; }
            if (c === "ー") { const v = out.match(/[aeiou]$/); out += v ? v[0] : ""; continue; }
            let r = PAIRS[c + (s[i + 1] || "")];
            if (r) i++;
            else r = BASE[c];
            if (r === undefined) { if (sokuon) sokuon = false; out += PUNCT[c] ?? c; continue; }
            if (sokuon) { out += r.startsWith("ch") ? "t" : /^[bcdfghjklmpqrstvwxyz]/.test(r) ? r[0] : ""; sokuon = false; }
            if (c === "ん" && /^[aeiouy]/.test(BASE[s[i + 1]] || PAIRS[(s[i + 1] || "") + (s[i + 2] || "")] || "")) r = "n'";
            out += r;
        }
        return sokuon ? out + "\u0000" : out;   // trailing っ: the next token doubles its consonant
    }
    const geminate = (r) => r.startsWith("ch") ? "t" + r : /^[bcdfghjkmpqrstvz]/.test(r) ? r[0] + r : r;

    // words kuromoji reads the "wrong" way for songs
    const FIX = { 愛し: "aishi", 私: "watashi", 僕ら: "bokura", 君ら: "kimira", 今日: "kyou", 明日: "ashita", 一人: "hitori", 二人: "futari" };

    // which tokens hang on the previous one instead of getting a space
    function glues(t, prev) {
        if (!prev) return false;
        const pp = prev.pos;
        if (prev.reading && /ッ$/.test(prev.reading)) return true;
        if (/^[っッ]/.test(t.surface_form)) return true;
        if (t.pos === "助動詞" && t.basic_form !== "です" && (pp === "動詞" || pp === "形容詞" || pp === "助動詞")) return true;
        if (t.pos === "助詞" && t.pos_detail_1 === "接続助詞" && /^[てでばり]$/.test(t.surface_form) && (pp === "動詞" || pp === "形容詞" || pp === "助動詞")) return true;
        if (t.pos_detail_1 === "接尾") return true;
        if (t.pos === "動詞" && t.pos_detail_1 === "非自立" && /^(て|で|ちゃ|じゃ)/.test(t.surface_form)) return true;
        if (t.pos === "動詞" && t.pos_detail_1 === "接尾") return true;
        return false;
    }

    function token(t) {
        const s = t.surface_form;
        if (/^\s+$/.test(s)) return " ";
        if (t.pos === "助詞") {
            if (s === "は") return "wa";
            if (s === "へ") return "e";
            if (s === "を") return "wo";
        }
        if (FIX[s]) return FIX[s];
        if (t.reading && t.reading !== "*" && JA_RE.test(s)) return kana(t.reading);
        if (KANA_RE.test(s)) return kana(s);
        return s.split("").map((c) => PUNCT[c] ?? c).join("");
    }

    function line(tokenizer, text) {
        const src = text.normalize("NFKC");
        if (!JA_RE.test(src)) return src;
        const toks = tokenizer.tokenize(src);
        let out = "", prev = null, prevOpen = false;
        let carry = false;
        for (const t of toks) {
            let r = token(t);
            if (carry) { r = geminate(r); carry = false; }
            if (r.endsWith("\u0000")) { r = r.slice(0, -1); carry = true; }
            if (r === " ") { if (!out.endsWith(" ")) out += " "; prev = null; prevOpen = false; continue; }
            const sf = t.surface_form;
            const opener = OPEN_S.test(sf);
            const punct = CLOSE_S.test(sf) || /^[,.!?~…:;]+$/.test(r);
            const join = !out || out.endsWith(" ") || prevOpen || punct || glues(t, prev)
                || (/^[A-Za-z0-9]/.test(r) && !JA_RE.test(t.surface_form) && prev && !JA_RE.test(prev.surface_form));
            out += (join ? "" : " ") + r;
            prevOpen = opener;
            prev = t;
        }
        return out.replace(/\s+/g, " ").replace(/ ([,.!?])/g, "$1").trim();
    }

    // a song counts as Japanese when there's kana in it (kanji alone could be Chinese)
    function isJapanese(lines) {
        const all = lines.join("\n");
        const k = (all.match(/[ぁ-ゖァ-ヺ]/g) || []).length;
        return k >= 4;
    }

    root.LetrasRomaji = { kana, line, isJapanese };
})(typeof window !== "undefined" ? window : globalThis);
