// letras · fuentes: where lyrics come from.
// Spotify's own (Musixmatch) first; if the song has none, or only plain text,
// look on LRCLIB and NetEase (good for Japanese/vocaloid songs) for a synced one.
// Result: { source, synced: bool, lines: [{ t: ms|null, text }], instrumental? }
const LetrasFuentes = (() => {
    const CACHE = "letras:v1:";
    const PICK = "letras:pick:";
    const MAX_CACHE = 150;

    // ── helpers ───────────────────────────────────────────────────────────
    const norm = (s) => (s || "").normalize("NFKC").toLowerCase().replace(/[‐‑–—]/g, "-")
        .replace(/[\s　]+/g, " ").replace(/[’'"“”「」『』]/g, "").trim();
    const clean = (s) => (s || "")
        .replace(/\s*[\(\[（【][^)\]）】]*(feat|ft\.|with|remaster|ver|version|edit|mix|mono|stereo|live|from|op|ed|tv|size|cover|prod)[^)\]）】]*[\)\]）】]/gi, "")
        .replace(/\s+-\s+.*(remaster|version|edit|mix|live|mono).*$/i, "")
        .replace(/\s*(feat\.?|ft\.)\s.*$/i, "")
        .trim();
    const fuzzy = (a, b) => {
        a = norm(clean(a)); b = norm(clean(b));
        return !!a && !!b && (a === b || a.includes(b) || b.includes(a));
    };

    function parseLRC(text) {
        const out = [];
        let offset = 0;
        for (const raw of (text || "").split(/\r?\n/)) {
            const off = raw.match(/^\[offset:\s*([+-]?\d+)\]/i);
            if (off) { offset = +off[1]; continue; }
            const stamps = [...raw.matchAll(/\[(\d+):(\d+(?:[.:]\d+)?)\]/g)];
            if (!stamps.length) continue;
            const words = raw.replace(/\[[^\]]*\]/g, "").replace(/<\d+:\d+(?:\.\d+)?>/g, "").trim();
            for (const m of stamps) {
                const t = Math.round((+m[1] * 60 + parseFloat(m[2].replace(":", "."))) * 1000) - offset;
                out.push({ t: Math.max(0, t), text: words });
            }
        }
        out.sort((a, b) => a.t - b.t);
        // NetEase puts credits ("作词 : …") as the first timed lines
        const credit = /^(作词|作曲|编曲|制作|混音|和声|吉他|贝斯|鼓|弦乐|录音|母带|监制|出品|发行|词|曲|编|vocal|lyrics?|composer|arrange[rd]?|music|作詞|編曲)\s*[:：]/i;
        while (out.length && credit.test(out[0].text)) out.shift();
        return out;
    }
    const plain = (text) => (text || "").split(/\r?\n/).map((l) => ({ t: null, text: l.trim() }));

    // ── sources ───────────────────────────────────────────────────────────
    async function spotify(track) {
        if (!track.uri.startsWith("spotify:track:")) return null;
        const id = track.uri.split(":")[2];
        const r = await Spicetify.CosmosAsync.get(
            `https://spclient.wg.spotify.com/color-lyrics/v2/track/${id}?format=json&vocalRemoval=false&market=from_token`
        ).catch(() => null);
        const ly = r?.lyrics;
        if (!ly?.lines?.length) return null;
        const synced = ly.syncType === "LINE_SYNCED";
        return {
            source: "Spotify" + (ly.providerDisplayName ? ` · ${ly.providerDisplayName}` : ""),
            synced,
            lang: ly.language,
            lines: ly.lines.map((l) => ({ t: synced ? +l.startTimeMs : null, text: (l.words || "").replace(/^♪$/, "") })),
        };
    }

    function fromLrclib(b, label = "LRCLIB") {
        if (!b) return null;
        if (b.instrumental) return { source: label, synced: false, instrumental: true, lines: [] };
        if (b.syncedLyrics) return { source: label, synced: true, lines: parseLRC(b.syncedLyrics) };
        if (b.plainLyrics) return { source: label, synced: false, lines: plain(b.plainLyrics) };
        return null;
    }
    async function lrclibGet(track) {
        const q = new URLSearchParams({
            track_name: track.title, artist_name: track.artist, album_name: track.album,
            duration: Math.round(track.duration / 1000),
        });
        const r = await fetch("https://lrclib.net/api/get?" + q, { headers: { "Lrclib-Client": "letras-spicetify" } }).catch(() => null);
        return r && r.ok ? r.json() : null;
    }
    async function lrclibSearch(query) {
        const r = await fetch("https://lrclib.net/api/search?" + new URLSearchParams(query), { headers: { "Lrclib-Client": "letras-spicetify" } }).catch(() => null);
        return r && r.ok ? r.json() : [];
    }
    async function lrclib(track) {
        let b = await lrclibGet(track);
        if (!b || (!b.syncedLyrics && !b.instrumental)) {
            // nothing, or plain text only: maybe another upload of the song is synced
            const res = await lrclibSearch({ track_name: clean(track.title), artist_name: track.artist.split(",")[0] });
            const near = res.filter((x) => Math.abs(x.duration * 1000 - track.duration) < 4000 && fuzzy(x.trackName, track.title));
            b = near.find((x) => x.syncedLyrics) || (b && b.plainLyrics ? b : near[0]) || null;
        }
        return fromLrclib(b);
    }

    const NE = "https://music.163.com/api";
    async function neteaseSearch(q) {
        const r = await Spicetify.CosmosAsync.get(`${NE}/search/get?s=${encodeURIComponent(q)}&type=1&limit=12`).catch(() => null);
        return r?.result?.songs || [];
    }
    async function neteaseLyric(id) {
        const r = await Spicetify.CosmosAsync.get(`${NE}/song/lyric?id=${id}&lv=1&kv=1&tv=-1`).catch(() => null);
        if (r?.nolyric || r?.pureMusic) return { source: "NetEase", synced: false, instrumental: true, lines: [] };
        const lrc = r?.lrc?.lyric;
        if (!lrc) return null;
        const lines = parseLRC(lrc);
        if (lines.length) return { source: "NetEase", synced: true, lines };
        return { source: "NetEase", synced: false, lines: plain(lrc.replace(/\[[^\]]*\]/g, "")) };
    }
    async function netease(track) {
        const songs = await neteaseSearch(`${clean(track.title)} ${track.artist}`);
        const ok = songs.filter((s) => Math.abs(s.duration - track.duration) < 3500);
        const best = ok.find((s) => fuzzy(s.name, track.title)) || ok.find((s) => s.artists?.some((a) => fuzzy(a.name, track.artist)));
        return best ? neteaseLyric(best.id) : null;
    }

    // ── cache ─────────────────────────────────────────────────────────────
    const store = {
        get(k) { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } },
        set(k, v) {
            try { localStorage.setItem(k, JSON.stringify(v)); }
            catch { prune(MAX_CACHE / 2); try { localStorage.setItem(k, JSON.stringify(v)); } catch {} }
        },
    };
    function prune(keep = MAX_CACHE) {
        const idx = store.get(CACHE + "idx") || [];
        while (idx.length > keep) localStorage.removeItem(CACHE + idx.shift());
        store.set(CACHE + "idx", idx);
    }
    function remember(id, value) {
        const idx = (store.get(CACHE + "idx") || []).filter((x) => x !== id);
        idx.push(id);
        store.set(CACHE + "idx", idx);
        store.set(CACHE + id, value);
        prune();
    }

    // ── public ────────────────────────────────────────────────────────────
    async function find(track, { force = false } = {}) {
        const id = track.uri;
        if (!force) {
            const c = store.get(CACHE + id);
            if (c) return c;
        }
        const pick = store.get(PICK + id);
        let res = null;
        if (pick) res = pick.from === "NetEase" ? await neteaseLyric(pick.id) : fromLrclib(pick.body);
        if (!res) {
            res = await spotify(track);
            if (!res || !res.synced) {
                // no lyrics, or only plain text: look for a synced version elsewhere
                let alt = await lrclib(track);
                if (!alt || !(alt.synced || alt.instrumental)) {
                    const ne = await netease(track);
                    if (ne && (!alt || ne.synced)) alt = ne;
                }
                if (alt && (!res || alt.synced || alt.instrumental)) res = alt;
            }
        }
        res = res || { source: null, synced: false, lines: [] };
        res.lines = trim(res.lines);
        if (res.source) remember(id, res);   // don't cache "nothing found", maybe it shows up later
        return res;
    }
    function trim(lines) {
        let a = 0, b = lines.length;
        while (a < b && !lines[a].text) a++;
        while (b > a && !lines[b - 1].text) b--;
        return lines.slice(a, b);
    }

    // manual search: both catalogues, best guesses first
    async function search(q, durationMs) {
        const [lr, ne] = await Promise.all([lrclibSearch({ q }), neteaseSearch(q)]);
        const near = (ms) => Math.abs(ms - durationMs) < 4000;
        const out = [
            ...lr.map((x) => ({
                from: "LRCLIB", key: "l" + x.id, title: x.trackName, artist: x.artistName, album: x.albumName,
                ms: x.duration * 1000, synced: !!x.syncedLyrics, body: x,
            })),
            ...ne.map((x) => ({
                from: "NetEase", key: "n" + x.id, id: x.id, title: x.name, artist: (x.artists || []).map((a) => a.name).join(", "),
                album: x.album?.name, ms: x.duration, synced: null,
            })),
        ];
        return out.sort((a, b) => (near(b.ms) - near(a.ms)) || ((b.synced === true) - (a.synced === true)));
    }
    async function choose(track, hit) {
        const id = track.uri;
        store.set(PICK + id, hit.from === "NetEase" ? { from: "NetEase", id: hit.id } : { from: "LRCLIB", body: hit.body });
        localStorage.removeItem(CACHE + id);
        return find(track, { force: true });
    }
    function forget(track) {
        const id = track.uri;
        localStorage.removeItem(CACHE + id);
        localStorage.removeItem(PICK + id);
    }
    function saveRomaji(track, res) {
        if (res.source) remember(track.uri, res);
    }

    return { find, search, choose, forget, saveRomaji, parseLRC, clean };
})();
