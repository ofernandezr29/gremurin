// estrenos · listas (extension): keeps your HOLOLIVE, VOCALOID and TOUHOU playlists up to date.
// Sources: your Liked Songs + the hololive/vocaloid releases Estrenos finds.
// ADD-ONLY: it never removes anything, and a song it added (or that was already
// there) is remembered, so if you take one out by hand it won't come back.
// It waits for you to press «activar» once on the Estrenos page (listas tab);
// from then on it runs on its own: a bit after Spotify starts, every 6 h, and
// after you like songs (checked at most every 10 min, on song change).
const Listas = (() => {
    const LS = {
        get: (k, d) => { try { const v = localStorage.getItem("listas:" + k); return v === null ? d : JSON.parse(v); } catch { return d; } },
        set: (k, v) => { try { localStorage.setItem("listas:" + k, JSON.stringify(v)); } catch {} },
    };
    const KINDS = {
        holo: { label: "HOLOLIVE", find: /^hololive$/i },
        vocaloid: { label: "VOCALOID", find: /^vocaloid$/i },
        touhou: { label: "TOUHOU", find: /^(touhou|東方)$/i },
    };
    // Touhou: arrangement circles. PURE ones release (almost) only Touhou arrangements;
    // PARTIAL ones only count when the song/album says 東方/Touhou.
    const TOUHOU_RE = /東方|touhou|\btoho\b|上海アリス|幻想郷|gensokyo/i;
    const CIRCLES_PURE = ["Alstroemeria Records", "凋叶棕", "RD-Sounds", "幽閉サテライト", "少女フラクタル", "豚乙女", "森羅万象", "EastNewSound",
        "魂音泉", "発熱巫女～ず", "ShibayanRecords", "暁Records", "SOUND HOLIC", "Silver Forest", "舞風", "交響アクティブNEETs", "Demetori",
        "Halozy", "C-CLAYS", "DiGiTAL WiNG", "Liz Triangle", "Foreground Eclipse", "A-One", "TatshMusicCircle", "SYNC.ART'S",
        "上海アリス幻樂団", "ZUN", "Pizuya's Cell", "Yuuhei Satellite", "Diao ye zong", "IRON ATTACK!", "Tokyo Active NEETs"];
    const CIRCLES_PARTIAL = ["IOSYS", "COOL&CREATE", "Unlucky Morpheus", "ARM", "beatMARIO", "Masayoshi Minoshima", "まらしぃ", "Marasy",
        "TAMUSIC", "UNDEAD CORPORATION", "SOUND HOLIC Vs. Eurobeat Union", "Eurobeat Union", "Camellia"];
    const VOC = /初音ミク|hatsune miku|重音テト|kasane teto|\bteto\b|\bgumi\b|鏡音|kagamine|巡音|megurine|\bkaito\b|\bmeiko\b|v flower|可不|\bkafu\b|星界|裏命|歌愛ユキ|kaai yuki|結月ゆかり|yuzuki yukari|東北きりたん|足立レイ|adachi rei|rei adachi|音街ウナ|otomachi una|小春六花|知声|\bvocaloid\b|ボカロ/i;
    // producers that (almost) only release vocaloid songs, even when the singer isn't credited
    const PRODUCERS = /^(pinocchiop|ピノキオピー|deco\*27|kanaria|iyowa|いよわ|maretu|wowaka|kairiki bear|かいりきベア|mitchie m|neru|giga|40mp|utsu-p|cosmo@暴走p|nayutalien|ナユタン星人|orangestar|chinozo)$/i;
    const SKIP = /instrumental|off ?vocal|karaoke|\binst\.?\)|カラオケ|オフボーカル/i;

    // ── classification ────────────────────────────────────────────────────
    // tracks: [{ uri, name, artists:[{name, uri}] }]
    function producersFrom(liked) {
        const per = new Map();
        for (const t of liked) {
            const voc = VOC.test(t.name + " " + t.artists.map((a) => a.name).join(" "));
            for (const a of t.artists) {
                const p = per.get(a.uri) || { n: 0, v: 0 };
                p.n++; if (voc) p.v++;
                per.set(a.uri, p);
            }
        }
        // a producer: 2+ liked songs that credit a voicebank, and most of theirs do
        return new Set([...per].filter(([, p]) => p.v >= 2 && p.v / p.n >= 0.6).map(([u]) => u));
    }
    function classify(t, ctx) {
        if (!t?.uri?.startsWith("spotify:track:") || SKIP.test(t.name)) return {};
        const names = t.artists.map((a) => a.name).join(" ");
        const said = TOUHOU_RE.test(t.name + " " + (t.album || ""));
        return {
            touhou: said || t.artists.some((a) => ctx.thPure?.has(a.uri)) || (said && t.artists.some((a) => ctx.thPartial?.has(a.uri))),
            holo: t.artists.some((a) => ctx.holo.has(a.uri)) || /hololive|ホロライブ/i.test(names),
            vocaloid: VOC.test(t.name + " " + names)
                || t.artists.some((a) => PRODUCERS.test(a.name) || ctx.producers.has(a.uri)),
        };
    }

    // ── playlists ─────────────────────────────────────────────────────────
    async function myPlaylists() {
        const r = await Spicetify.Platform.RootlistAPI.getContents({});
        const flat = [];
        const walk = (it) => { for (const x of it.items || []) x.type === "folder" ? walk(x) : flat.push(x); };
        walk(r);
        const me = Spicetify.Platform.username || (await Spicetify.Platform.UserAPI?.getUser?.())?.username;
        return flat.filter((p) => p.uri?.startsWith("spotify:playlist:") && (!me || p.owner?.username === me));
    }
    async function target(kind, { create = false } = {}) {
        let uri = LS.get("uri:" + kind, null);
        const mine = await myPlaylists();
        if (uri && mine.some((p) => p.uri === uri)) return uri;
        const found = mine.find((p) => KINDS[kind].find.test((p.name || "").trim()));
        if (found) uri = found.uri;
        else if (create) uri = await Spicetify.Platform.RootlistAPI.createPlaylist(KINDS[kind].label, { before: "start" });
        else return null;
        LS.set("uri:" + kind, uri);
        return uri;
    }
    async function contents(uri) {
        const c = await Spicetify.Platform.PlaylistAPI.getContents(uri, { limit: 10000 });
        return c?.items || [];
    }

    // tracks of the hololive / vocaloid releases Estrenos found (last 60 days)
    async function releaseTracks() {
        const items = (Estrenos.cached()?.items || [])
            .filter((r) => (r.holo || r.vocaloid) && Date.parse(r.date) > Date.now() - 60 * 86400000 && Date.parse(r.date) <= Date.now() + 86400000);
        const out = [];
        for (const r of items) {
            try {
                const res = await EstrenosGQL(Spicetify.GraphQL.Definitions.queryAlbumTracks, { uri: r.uri, offset: 0, limit: 50 });
                for (const it of res.data?.albumUnion?.tracksV2?.items || []) {
                    const t = it.track;
                    out.push({
                        uri: t.uri, name: t.name, release: r,
                        artists: (t.artists?.items || []).map((a) => ({ name: a.profile?.name || "", uri: a.uri })),
                    });
                }
            } catch {}
        }
        return out;
    }

    // touhou circles → artist uris (search, cached a week)
    async function touhouArtists() {
        const accept = (q, x) => norm(x) === norm(q);
        let pure = await resolve("touhou", CIRCLES_PURE, accept);
        let partial = await resolve("touhou-p", CIRCLES_PARTIAL, accept);
        // a search hit with the same name could be someone else (generic names like «A-One»):
        // only trust a "pure" circle whose releases mention Touhou; otherwise treat it as partial
        // (distinctive circle names like 凋叶棕 or RD-Sounds are trusted: their album titles rarely say 東方)
        const GENERIC = new Set(["A-One", "ZUN", "Silver Forest", "IRON ATTACK!", "Halozy", "C-CLAYS", "Pizuya's Cell", "Crest", "Demetori"].map(norm));
        const verif = LS.get("verificado", {});
        for (const a of pure) {
            if (!GENERIC.has(norm(a.name))) { verif[a.uri] = true; continue; }
            if (verif[a.uri] === undefined) {
                const rels = await discography(a.uri).catch(() => null);
                if (!rels) continue;
                verif[a.uri] = rels.some((r) => TOUHOU_RE.test(r.name));
            }
        }
        LS.set("verificado", verif);
        partial = [...partial, ...pure.filter((a) => verif[a.uri] === false)];
        pure = pure.filter((a) => verif[a.uri] !== false);
        return { pure: new Set(pure.map((a) => a.uri)), partial: new Set(partial.map((a) => a.uri)), list: [...pure, ...partial.map((a) => ({ ...a, partial: true }))] };
    }
    // other people's Touhou playlists you saved (e.g. «Touhou Project | 東方Project»): good seeds
    async function seedTracks() {
        const r = await Spicetify.Platform.RootlistAPI.getContents({});
        const flat = [];
        const walk = (it) => { for (const x of it.items || []) x.type === "folder" ? walk(x) : flat.push(x); };
        walk(r);
        const mine = LS.get("uri:touhou", null);
        const out = [];
        for (const p of flat.filter((p) => p.uri !== mine && TOUHOU_RE.test(p.name || ""))) {
            for (const x of await contents(p.uri).catch(() => [])) {
                if (x.uri?.startsWith("spotify:track:"))
                    out.push({ uri: x.uri, name: x.name || "", album: x.album?.name || "", artists: (x.artists || []).map((a) => ({ name: a.name, uri: a.uri })) });
            }
        }
        return out;
    }

    // ── sync ──────────────────────────────────────────────────────────────
    // dry: just say what would be added
    let running = null;
    function sync({ dry = false } = {}) {
        if (running) return running;
        running = (async () => {
            const lib = await Spicetify.Platform.LibraryAPI.getTracks({ limit: 20000, offset: 0 });
            const liked = (lib?.items || lib || []).map((t) => ({ uri: t.uri, name: t.name, album: t.album?.name || "", artists: (t.artists || []).map((a) => ({ name: a.name, uri: a.uri })) }));
            const holoArtists = new Set((await Estrenos.artists()).filter((a) => a.holo).map((a) => a.uri));
            const th = await touhouArtists();
            const ctx = { holo: holoArtists, producers: producersFrom(liked), thPure: th.pure, thPartial: th.partial };
            const fresh = LS.get("estrenos", true) ? await releaseTracks() : [];
            const seeds = await seedTracks();

            const plan = {};
            for (const kind of Object.keys(KINDS)) {
                const uri = await target(kind, { create: !dry });
                const have = new Set(uri ? (await contents(uri)).map((x) => x.uri) : []);
                const done = new Set(LS.get("hechas:" + kind, []));
                const add = [], seen = new Set();
                const consider = (t, from) => {
                    if (seen.has(t.uri) || have.has(t.uri) || done.has(t.uri) || SKIP.test(t.name)) return;
                    const c = classify(t, ctx);
                    // track level: a holo release can carry songs by non-holo artists (compilations)
                    const ok = c[kind] || (from === "lista" && kind === "touhou");
                    if (!ok) return;
                    seen.add(t.uri);
                    add.push({ uri: t.uri, name: t.name, artist: t.artists.map((a) => a.name).join(", "), from });
                };
                liked.forEach((t) => consider(t, "favoritas"));
                fresh.forEach((t) => consider(t, "estreno"));
                if (kind === "touhou") seeds.forEach((t) => consider(t, "lista"));
                plan[kind] = { uri, add, have: have.size };

                if (dry || !uri) continue;
                for (let i = 0; i < add.length; i += 100)
                    await Spicetify.Platform.PlaylistAPI.add(uri, add.slice(i, i + 100).map((x) => x.uri), { after: "end" });
                // remember everything that's in there now, so removals by hand stick
                LS.set("hechas:" + kind, [...new Set([...done, ...have, ...add.map((x) => x.uri)])]);
                if (add.length) {
                    const log = LS.get("log", []);
                    LS.set("log", [...add.map((x) => ({ ...x, kind, at: Date.now() })), ...log].slice(0, 200));
                }
            }
            if (!dry) LS.set("ultima", Date.now());
            const total = Object.values(plan).reduce((n, p) => n + p.add.length, 0);
            if (!dry && total && LS.get("avisar", true))
                Spicetify.showNotification("listas: " + Object.keys(plan).filter((k) => plan[k].add.length).map((k) => `${plan[k].add.length} a ${KINDS[k].label}`).join(" · "));
            return plan;
        })().finally(() => { running = null; });
        return running;
    }

    // take back one the plugin added (from the log)
    async function undo(entry) {
        const uri = LS.get("uri:" + entry.kind, null);
        if (!uri) return;
        const rows = (await contents(uri)).filter((x) => x.uri === entry.uri);
        if (rows.length) await Spicetify.Platform.PlaylistAPI.remove(uri, rows.map((x) => ({ uri: x.uri, uid: x.uid })));
        LS.set("log", LS.get("log", []).filter((x) => !(x.uri === entry.uri && x.kind === entry.kind)));
    }

    const active = () => LS.get("activo", false);
    const setActive = (v) => LS.set("activo", !!v);

    // ── descubrir: whole discographies, not just your songs ────────────────
    // hololive: every talent + the group/unit artists. vocaloid: the voicebanks
    // (their pages carry every producer song that credits them) + producers.
    // Incremental: each release is read once (listas:albumes:<kind>), so after
    // the first long pass only new releases cost anything. Playlists stop at
    // 9,900 songs (Spotify's limit is 10,000).
    const CAP = 9900;
    const HOLO_GROUPS = ["hololive IDOL PROJECT", "hololive English", "hololive -Advent-", "hololive -Promise-", "hololive -Myth-",
        "hololive -Justice-", "hololive DEV_IS", "ReGLOSS", "FLOW GLOW", "holoX", "hololive Indonesia", "Hololive Production"];
    const VOICEBANKS = ["Hatsune Miku", "Kasane Teto", "GUMI", "Kagamine Rin", "Kagamine Len", "Megurine Luka", "KAITO", "MEIKO",
        "v flower", "可不", "星界", "裏命", "IA", "Otomachi Una", "Adachi Rei", "Kaai Yuki", "Yuzuki Yukari"];
    const PRODUCER_NAMES = ["PinocchioP", "DECO*27", "Kanaria", "Iyowa", "MARETU", "wowaka", "Kairiki bear", "Mitchie M", "Neru",
        "Giga", "40mP", "Utsu-P", "cosMo@Bousou-P", "Nayutalien", "Orangestar", "Chinozo"];
    const norm = (x) => (x || "").normalize("NFKC").toLowerCase().replace(/[\s\-_・.]+/g, "");
    const titleKey = (name) => norm((name || "").replace(/\s*[\(\[（【][^)\]）】]*[\)\]）】]/g, "").replace(/\s+-\s+.*$/, ""));
    const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
    async function gql(def, vars, tries = 4) {
        for (let i = 0; ; i++) {
            try {
                const r = await EstrenosGQL(def, vars);
                if (r?.errors?.length && !r.data) throw r.errors;
                return r;
            } catch (e) { if (i >= tries) throw e; await sleep(1500 * 2 ** i); }   // rate limits: back off
        }
    }
    const DISCO = { name: "queryArtistDiscographyAll", operation: "query", sha256Hash: "9380995a9d4663cbcb5113fef3c6aabf70ae6d407ba61793fd01e2a1dd6929b0", value: null };

    async function findArtist(name, accept) {
        const r = await gql(Spicetify.GraphQL.Definitions.searchModalResults, {
            searchTerm: name, offset: 0, limit: 10, numberOfTopResults: 10, includeAudiobooks: false, includePreReleases: false,
            includeLocalConcertsField: false, includeArtistHasConcertsField: false, includeAuthors: false,
        });
        const arts = (r.data?.searchV2?.topResultsV2?.itemsV2 || []).map((x) => x.item?.data).filter((d) => d?.__typename === "Artist");
        return arts.find((a) => accept(a.profile?.name || "")) || null;
    }
    // name → artist uri, cached a week (misses retried after a day)
    async function resolve(kind, names, accept) {
        const cache = LS.get("artistas:" + kind, {});
        const out = [];
        for (const n of names) {
            const c = cache[n];
            if (c && Date.now() - c.at < (c.uri ? 7 : 1) * 86400000) { if (c.uri) out.push({ uri: c.uri, name: c.name }); continue; }
            const a = await findArtist(n, (x) => accept(n, x)).catch(() => null);
            cache[n] = { uri: a?.uri || null, name: a?.profile?.name || n, at: Date.now() };
            if (a) out.push({ uri: a.uri, name: a.profile.name });
        }
        LS.set("artistas:" + kind, cache);
        return [...new Map(out.map((a) => [a.uri, a])).values()];
    }
    async function discography(uri) {
        const out = [];
        for (let off = 0; ; off += 100) {
            const r = await gql(DISCO, { uri, offset: off, limit: 100 });
            const all = r.data?.artistUnion?.discography?.all;
            const items = (all?.items || []).flatMap((x) => x.releases?.items || []);
            for (const it of items) if (it.type !== "COMPILATION") out.push({ uri: it.uri || "spotify:album:" + it.id, name: it.name || "", date: it.date?.isoString || "" });
            if (!items.length || off + 100 >= (all?.totalCount || 0)) break;
        }
        return out;
    }

    let discovering = null;
    const progress = { text: "", subs: new Set() };
    const say = (t) => { progress.text = t; progress.subs.forEach((f) => f(t)); };
    // dry: count only (no writes); maxArtists / maxReleases: for quick tests
    function descubrir({ dry = false, maxArtists = Infinity, maxReleases = Infinity } = {}) {
        if (discovering) return discovering;
        discovering = (async () => {
            const lib = await Spicetify.Platform.LibraryAPI.getTracks({ limit: 20000, offset: 0 });
            const liked = (lib?.items || lib || []).map((t) => ({ uri: t.uri, name: t.name, album: t.album?.name || "", artists: (t.artists || []).map((a) => ({ name: a.name, uri: a.uri })) }));
            const producers = producersFrom(liked);
            const holoSet = new Set((await Estrenos.artists()).filter((a) => a.holo).map((a) => a.uri));
            const result = {};

            for (const kind of Object.keys(KINDS)) {
                say(`${KINDS[kind].label}: buscando artistas…`);
                let artists;
                if (kind === "holo") {
                    artists = await resolve(kind, [...Estrenos.HOLO, ...HOLO_GROUPS], (_, x) => Estrenos.isHolo(x) || /hololive|regloss|flow glow|holox/i.test(x));
                    artists.forEach((a) => holoSet.add(a.uri));
                } else if (kind === "touhou") {
                    artists = (await touhouArtists()).list;
                } else {
                    artists = await resolve(kind, [...VOICEBANKS, ...PRODUCER_NAMES], (q, x) => norm(x) === norm(q) || VOC.test(x) || PRODUCERS.test(x));
                    for (const u of producers) if (!artists.some((a) => a.uri === u)) artists.push({ uri: u, name: "productor" });
                }
                const th = await touhouArtists();
                const ctx = { holo: holoSet, producers, thPure: th.pure, thPartial: th.partial };
                const uri = await target(kind, { create: !dry });
                const rows = uri ? await contents(uri) : [];
                const have = new Set(rows.map((x) => x.uri));
                const keys = new Set(rows.map((x) => titleKey(x.name) + "|" + (x.artists?.[0]?.uri || "")));
                const done = new Set(LS.get("hechas:" + kind, []));
                const seenAlb = new Set(LS.get("albumes:" + kind, []));
                let added = 0, pending = [];
                const flush = async () => {
                    if (!pending.length) return;
                    const room = CAP - have.size;
                    const batch = pending.slice(0, Math.max(0, room));
                    if (dry) { batch.forEach((x) => have.add(x.uri)); added += batch.length; result.sample ||= []; result.sample.push(...batch.slice(0, 5)); pending = []; return; }
                    for (let i = 0; i < batch.length; i += 100)
                        await Spicetify.Platform.PlaylistAPI.add(uri, batch.slice(i, i + 100).map((x) => x.uri), { after: "end" });
                    batch.forEach((x) => { have.add(x.uri); done.add(x.uri); });
                    added += batch.length;
                    LS.set("hechas:" + kind, [...done]);
                    LS.set("albumes:" + kind, [...seenAlb]);
                    const log = LS.get("log", []);
                    LS.set("log", [...batch.slice(0, 50).map((x) => ({ ...x, kind, at: Date.now() })), ...log].slice(0, 200));
                    if (batch.length < pending.length) LS.set("llena:" + kind, true);
                    pending = [];
                };

                for (let ai = 0; ai < Math.min(artists.length, maxArtists); ai++) {
                    if (have.size >= CAP) { LS.set("llena:" + kind, true); break; }
                    const a = artists[ai];
                    let rels = [];
                    try { rels = (await discography(a.uri)).filter((r) => !seenAlb.has(r.uri)); } catch { continue; }
                    rels.sort((x, y) => Date.parse(y.date || 0) - Date.parse(x.date || 0));
                    rels = rels.slice(0, maxReleases);
                    for (let ri = 0; ri < rels.length; ri++) {
                        say(`${KINDS[kind].label}: ${a.name} (${ai + 1}/${artists.length}) · lanzamiento ${ri + 1}/${rels.length} · +${added + pending.length}`);
                        let tracks = [];
                        try {
                            const r = await gql(Spicetify.GraphQL.Definitions.queryAlbumTracks, { uri: rels[ri].uri, offset: 0, limit: 300 });
                            tracks = (r.data?.albumUnion?.tracksV2?.items || []).map((it) => ({
                                uri: it.track.uri, name: it.track.name, album: rels[ri].name,
                                artists: (it.track.artists?.items || []).map((x) => ({ name: x.profile?.name || "", uri: x.uri })),
                            }));
                        } catch { continue; }
                        for (const t of tracks) {
                            if (have.has(t.uri) || done.has(t.uri) || SKIP.test(t.name)) continue;
                            const c = classify(t, ctx);
                            if (!c[kind]) continue;
                            const k = titleKey(t.name) + "|" + (t.artists[0]?.uri || "");
                            if (keys.has(k)) { done.add(t.uri); continue; }   // same song from another release
                            keys.add(k);
                            pending.push({ uri: t.uri, name: t.name, artist: t.artists.map((x) => x.name).join(", "), from: "descubrir" });
                        }
                        seenAlb.add(rels[ri].uri);
                        if (pending.length >= 200) await flush();
                        await sleep(120);
                    }
                    await flush();
                    if (!dry) LS.set("albumes:" + kind, [...seenAlb]);
                }
                await flush();
                result[kind] = { added, total: have.size, artists: artists.length, full: !!LS.get("llena:" + kind, false) };
            }
            if (!dry) LS.set("descubierto", Date.now());
            say("");
            const got = Object.keys(result).filter((k) => KINDS[k] && result[k].added);
            if (!dry && got.length && LS.get("avisar", true))
                Spicetify.showNotification("descubrir: " + got.map((k) => `+${result[k].added} a ${KINDS[k].label}`).join(" · "));
            return result;
        })().finally(() => { discovering = null; });
        return discovering;
    }
    const onProgress = (f) => { progress.subs.add(f); f(progress.text); return () => progress.subs.delete(f); };

    return {
        sync, undo, active, setActive, descubrir, onProgress,
        discovering: () => !!discovering,
        log: () => LS.get("log", []), last: () => LS.get("ultima", 0), LS, KINDS,
    };
})();

(function listasAuto() {
    if (!window.Spicetify?.Platform?.PlaylistAPI || !EstrenosGQL.ready() || typeof Estrenos === "undefined") { setTimeout(listasAuto, 1000); return; }
    let lastRun = 0;
    const run = () => {
        if (!Listas.active() || Date.now() - lastRun < 10 * 60000) return;
        lastRun = Date.now();
        Listas.sync()
            .then(() => { if (Listas.LS.get("descubrir", true) && Date.now() - Listas.LS.get("descubierto", 0) > 20 * 3600000) return Listas.descubrir(); })
            .catch(() => {});
    };
    setTimeout(run, 90000);
    setInterval(() => { lastRun = 0; run(); }, 6 * 3600000);
    Spicetify.Player.addEventListener("songchange", run);
})();
