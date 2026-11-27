// letras · motor: shared by the page, the bar feed and karaoke (loaded as an
// extension, so it's alive even when the lyrics page isn't open).
// - LetrasLS: tiny localStorage wrapper ("letras:" keys)
// - LetrasMotor.track(): what's playing, as { uri, title, artist, album, duration, cover }
// - LetrasMotor.get(track): lyrics + romaji (one fetch per song, shared by everyone)
// - LetrasMotor.tokens(text): kuromoji tokens with furigana/romaji, for study mode
const LetrasLS = {
    get: (k, d) => { try { const v = localStorage.getItem("letras:" + k); return v === null ? d : JSON.parse(v); } catch { return d; } },
    set: (k, v) => { try { localStorage.setItem("letras:" + k, JSON.stringify(v)); } catch {} },
};

const LetrasMotor = (() => {
    const ROMAJI_V = 2;   // bump when romaji.js changes so cached romaji is redone

    // kuromoji ships in vendor-kuromoji.js; its dictionary (17 MB, mecab-ipadic) is
    // fetched once from jsdelivr and then lives in Spotify's HTTP cache.
    const DICT = "https://cdn.jsdelivr.net/npm/kuromoji@0.1.2/dict/";
    let tkPromise = null;
    function tokenizer() {
        if (tkPromise) return tkPromise;
        tkPromise = new Promise((resolve, reject) => {
            if (!window.kuromoji) return reject(new Error("kuromoji no está cargado"));
            // kuromoji path.join()s the URL into "https:/cdn…", which the browser
            // would resolve against xpui.app.spotify.com; put the slash back.
            const XHR = XMLHttpRequest.prototype, open = XHR.open;
            XHR.open = function (m, url, ...rest) {
                if (typeof url === "string" && url.startsWith("https:/cdn.jsdelivr.net/")) url = url.replace("https:/", "https://");
                return open.call(this, m, url, ...rest);
            };
            window.kuromoji.builder({ dicPath: DICT }).build((err, tk) => {
                XHR.open = open;
                err ? reject(err) : resolve(tk);
            });
        }).catch((e) => { tkPromise = null; throw e; });
        return tkPromise;
    }

    function track() {
        const it = Spicetify.Player?.data?.item || Spicetify.Player?.data?.track;
        if (!it?.uri) return null;
        const md = it.metadata || {};
        const img = it.album?.images?.find((i) => i.label === "large") || it.album?.images?.[0];
        const cover = (img?.url || md.image_url || "").replace(/^spotify:image:/, "https://i.scdn.co/image/");
        return {
            uri: it.uri,
            title: it.name || md.title || "",
            artist: it.artists?.map((a) => a.name).join(", ") || md.artist_name || "",
            album: it.album?.name || md.album_title || "",
            duration: it.duration?.milliseconds || +md.duration || Spicetify.Player.getDuration(),
            cover,
        };
    }

    function romanizeLine(tk, t) {
        if (!t) return "";
        // some uploads already carry it: "可愛いだけ (Kawaii dake)"
        const m = t.match(/^(.*\S)\s*[（(]([^()（）]*[a-z][^()（）]*)[)）]\s*$/i);
        if (m && /[぀-ヿ]/.test(m[1]) && !/[぀-ヿ一-鿿]/.test(m[2])) return m[2].trim();
        return LetrasRomaji.line(tk, t);
    }

    // one in-flight/finished lookup per song, so page + bar + karaoke share it
    const mem = new Map();
    function get(t, { force = false, onLines } = {}) {
        if (!force && mem.has(t.uri)) {
            const p = mem.get(t.uri);
            if (onLines) p.lines.then(onLines, () => {});
            return p.full;
        }
        let gotLines;
        const lines = new Promise((r, j) => (gotLines = { r, j }));
        const full = (async () => {
            let res;
            try { res = await LetrasFuentes.find(t, { force }); }
            catch (e) { gotLines.j(e); throw e; }
            res.ja = LetrasRomaji.isJapanese(res.lines.map((l) => l.text));
            if (res.romajiV !== ROMAJI_V) res.romaji = null;
            gotLines.r(res);
            if (res.ja && !res.romaji) {
                const tk = await tokenizer();
                res.romaji = res.lines.map((l) => romanizeLine(tk, l.text));
                res.romajiV = ROMAJI_V;
                LetrasFuentes.saveRomaji(t, res);
            }
            return res;
        })();
        full.catch(() => mem.delete(t.uri));
        if (mem.size > 30) mem.delete(mem.keys().next().value);
        mem.set(t.uri, { lines, full });
        if (onLines) lines.then(onLines, () => {});
        return full;
    }
    function forget(t) { mem.delete(t.uri); LetrasFuentes.forget(t); }   // drop cache + manual pick
    function drop(t) { mem.delete(t.uri); }                               // just the in-memory copy

    // the line playing at `ms` (index into res.lines, -1 before the first)
    function lineAt(res, ms) {
        if (!res?.synced) return -1;
        let cur = -1;
        for (let i = 0; i < res.lines.length; i++) { if (res.lines[i].t <= ms) cur = i; else break; }
        return cur;
    }
    const offset = (t) => (t ? LetrasLS.get("off:" + t.uri, 0) : 0);

    // ── study mode: tokens with furigana ───────────────────────────────────
    const toHira = (s) => (s || "").replace(/[ァ-ヶ]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0x60));
    const KANJI = /[一-鿿々〆ヵヶ]/;
    async function tokens(text) {
        const tk = await tokenizer();
        const src = (text || "").normalize("NFKC");
        return tk.tokenize(src).map((t) => {
            const s = t.surface_form;
            const read = t.reading && t.reading !== "*" ? toHira(t.reading) : "";
            const word = !/^(記号|助詞|助動詞)$/.test(t.pos) && /[぀-ヿ一-鿿]/.test(s);
            return {
                s, read, kanji: KANJI.test(s),
                ro: LetrasRomaji.line(tk, s),
                base: t.basic_form && t.basic_form !== "*" ? t.basic_form : s,
                pos: t.pos, word,
            };
        });
    }
    // split "見える"/"みえる" into [["見","み"],["える",""]] so furigana only sits on kanji
    function ruby(surface, read) {
        if (!KANJI.test(surface) || !read) return [[surface, ""]];
        const hs = toHira(surface);
        let a = 0, b = 0;
        while (a < hs.length && a < read.length && hs[a] === read[a] && !KANJI.test(surface[a])) a++;
        while (b < hs.length - a && b < read.length - a && hs[hs.length - 1 - b] === read[read.length - 1 - b] && !KANJI.test(surface[surface.length - 1 - b])) b++;
        const out = [];
        if (a) out.push([surface.slice(0, a), ""]);
        out.push([surface.slice(a, surface.length - b), read.slice(a, read.length - b)]);
        if (b) out.push([surface.slice(surface.length - b), ""]);
        return out;
    }

    return { tokenizer, track, get, forget, drop, lineAt, offset, tokens, ruby, toHira };
})();
