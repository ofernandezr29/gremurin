// estrenos · datos (extension): new releases from the artists you actually
// listen to — the ones you follow plus anyone with 2+ songs in your Liked Songs —
// tagged hololive / vocaloid. Also checks twice a day in the background and pops
// a Spotify notification when something new is out.
// GraphQL: Spicetify.GraphQL.Request sometimes never shows up (wrapper race on
// Spotify 1.3.8); Platform.GraphQLLoader is the same function underneath.
const EstrenosGQL = Object.assign(
    (def, vars) => (window.Spicetify?.GraphQL?.Request || Spicetify.Platform.GraphQLLoader)(def, vars),
    { ready: () => !!(window.Spicetify?.GraphQL?.Request || window.Spicetify?.Platform?.GraphQLLoader) });

const Estrenos = (() => {
    // hololive talents (gremurin's birthday list + their Japanese names on Spotify)
    const HOLO = ["Tokino Sora", "Roboco", "AZKi", "Sakura Miko", "Hoshimachi Suisei", "Shirakami Fubuki", "Natsuiro Matsuri", "Aki Rosenthal", "Akai Haato", "Nakiri Ayame", "Yuzuki Choco", "Oozora Subaru", "Ookami Mio", "Nekomata Okayu", "Inugami Korone", "Usada Pekora", "Shiranui Flare", "Shirogane Noel", "Houshou Marine", "Tsunomaki Watame", "Tokoyami Towa", "Himemori Luna", "Yukihana Lamy", "Momosuzu Nene", "Shishiro Botan", "Omaru Polka", "La+ Darknesss", "Takane Lui", "Hakui Koyori", "Sakamata Chloe", "Kazama Iroha", "Achichi Mela", "Sorashina Sopia", "Suzuna Tsuzuri", "Hyakuto Kyoko", "Ayunda Risu", "Moona Hoshinova", "Airani Iofifteen", "Kureiji Ollie", "Anya Melfissa", "Pavolia Reine", "Vestia Zeta", "Kaela Kovalskia", "Kobo Kanaeru", "Mori Calliope", "Takanashi Kiara", "Ninomae Ina'nis", "Watson Amelia", "IRyS", "Ouro Kronii", "Hakos Baelz", "Shiori Novella", "Koseki Bijou", "Nerissa Ravencroft", "Fuwawa Abyssgard", "Mococo Abyssgard", "Elizabeth Rose Bloodflame", "Gigi Murin", "Cecilia Immergreen", "Raora Panthera", "Otonose Kanade", "Ichijou Ririka", "Juufuutei Raden", "Todoroki Hajime", "Isaki Riona", "Koganei Niko", "Mizumiya Su", "Rindo Chihaya", "Kikirara Vivi", "ときのそら", "ロボ子さん", "さくらみこ", "星街すいせい", "白上フブキ", "夏色まつり", "赤井はあと", "アキ・ローゼンタール", "湊あくあ", "紫咲シオン", "百鬼あやめ", "癒月ちょこ", "大空スバル", "大神ミオ", "猫又おかゆ", "戌神ころね", "兎田ぺこら", "不知火フレア", "白銀ノエル", "宝鐘マリン", "天音かなた", "角巻わため", "常闇トワ", "姫森ルーナ", "雪花ラミィ", "桃鈴ねね", "獅白ぼたん", "尾丸ポルカ", "ラプラス・ダークネス", "鷹嶺ルイ", "博衣こより", "沙花叉クロヱ", "風真いろは", "火威青", "音乃瀬奏", "一条莉々華", "儒烏風亭らでん", "轟はじめ", "FUWAMOCO"];
    const VOCALOID = /初音ミク|hatsune miku|重音テト|kasane teto|\bteto\b|\bgumi\b|鏡音|kagamine|巡音|megurine|\bkaito\b|\bmeiko\b|v flower|\bflower\b|可不|\bkafu\b|星界|\bsekai\b|裏命|\brime\b|歌愛ユキ|kaai yuki|結月ゆかり|yuzuki yukari|東北きりたん|足立レイ|adachi rei|音街ウナ|otomachi una|小春六花|知声|ナースロボ|\bvocaloid\b|ボカロ|synthesizer v/i;
    const GIGI = /gigi murin/i;
    const VOICEBANK = /^(初音ミク|hatsune miku|重音テト|kasane teto|gumi|鏡音リン|鏡音レン|kagamine rin|kagamine len|巡音ルカ|megurine luka|kaito|meiko|v flower|flower|可不|kafu|星界|sekai|裏命|rime|歌愛ユキ|kaai yuki|結月ゆかり|yuzuki yukari|足立レイ|adachi rei|音街ウナ|otomachi una|小春六花|知声|ia)$/i;

    const LS = {
        get: (k, d) => { try { const v = localStorage.getItem("estrenos:" + k); return v === null ? d : JSON.parse(v); } catch { return d; } },
        set: (k, v) => { try { localStorage.setItem("estrenos:" + k, JSON.stringify(v)); } catch {} },
    };
    const words = (s) => (s || "").normalize("NFKC").toLowerCase().replace(/[’‘`]/g, "'").replace(/[^\p{L}\p{N}+']+/gu, " ").trim().split(" ").sort().join(" ");
    const HOLOSET = new Set(HOLO.map(words));
    const isHolo = (name) => HOLOSET.has(words(name)) || /hololive|ホロライブ/i.test(name);

    async function artists() {
        const out = new Map();
        const add = (uri, name, why) => {
            if (!uri?.startsWith("spotify:artist:")) return;
            const a = out.get(uri) || { uri, name, follow: false, likes: 0, vocaloid: false };
            if (why === "follow") a.follow = true; else a.likes++;
            out.set(uri, a);
        };
        const f = await Spicetify.Platform.LibraryAPI.getContents({ filters: ["1"], sortOrder: ["0"], textFilter: "", offset: 0, limit: 50000 }).catch(() => null);
        for (const a of f?.items || []) add(a.uri, a.name, "follow");
        const t = await Spicetify.Platform.LibraryAPI.getTracks({ limit: 10000, offset: 0 }).catch(() => null);
        const tracks = t?.items || t || [];
        for (const tr of tracks) {
            const names = (tr.artists || []).map((a) => a.name).join(" ") + " " + (tr.name || "");
            const voc = VOCALOID.test(names);
            for (const a of tr.artists || []) {
                add(a.uri, a.name, "like");
                if (voc) out.get(a.uri) && (out.get(a.uri).vocaloid = true);
            }
        }
        return [...out.values()]
            .filter((a) => a.follow || a.likes >= 2 || isHolo(a.name))
            // the voicebanks themselves (Hatsune Miku, 重音テト…) "release" every producer's song;
            // skip their pages, the producers you like are already on the list
            .filter((a) => !VOICEBANK.test(a.name))
            .map((a) => ({ ...a, holo: isHolo(a.name), gigi: GIGI.test(a.name), vocaloid: a.vocaloid || VOCALOID.test(a.name) }))
            .sort((a, b) => (b.follow - a.follow) || (b.likes - a.likes))
            .slice(0, 220);
    }

    async function releasesOf(artist) {
        const { data, errors } = await EstrenosGQL(
            { name: "queryArtistDiscographyAll", operation: "query", sha256Hash: "9380995a9d4663cbcb5113fef3c6aabf70ae6d407ba61793fd01e2a1dd6929b0", value: null },
            { uri: artist.uri, offset: 0, limit: 12 });
        if (errors) throw errors;
        const items = (data?.artistUnion?.discography?.all?.items || []).flatMap((r) => r.releases?.items || []);
        return items.map((r) => ({
            uri: r.uri || "spotify:album:" + r.id,
            id: r.id,
            name: r.name,
            type: (r.type || "").toLowerCase(),
            date: r.date?.isoString || (r.date?.year ? r.date.year + "-01-01" : ""),
            precision: r.date?.precision || "",
            cover: (r.coverArt?.sources || []).sort((a, b) => (a.width || 0) - (b.width || 0)).find((s) => (s.width || 0) >= 250)?.url || r.coverArt?.sources?.[0]?.url || "",
            tracks: r.tracks?.totalCount || 0,
            artist: artist.name, artistUri: artist.uri,
            holo: artist.holo, gigi: artist.gigi, vocaloid: artist.vocaloid || VOCALOID.test(r.name),
        }));
    }

    // scan every artist (4 at a time); onProgress(done, total)
    let running = null;
    function scan({ onProgress } = {}) {
        if (running) return running;
        running = (async () => {
            const list = await artists();
            const since = Date.now() - 180 * 86400000;
            const found = new Map();
            let done = 0, i = 0;
            const worker = async () => {
                while (i < list.length) {
                    const a = list[i++];
                    try {
                        for (const r of await releasesOf(a)) {
                            const t = Date.parse(r.date);
                            if (!(t >= since) || r.precision === "YEAR") continue;
                            const old = found.get(r.uri);
                            if (old) { // collabs: keep every artist we care about
                                if (!old.artist.split(", ").includes(a.name)) old.artist += ", " + a.name;
                                old.holo ||= r.holo; old.gigi ||= r.gigi; old.vocaloid ||= r.vocaloid;
                            } else found.set(r.uri, r);
                        }
                    } catch {}
                    onProgress?.(++done, list.length);
                }
            };
            await Promise.all([worker(), worker(), worker(), worker()]);
            const items = [...found.values()].sort((a, b) => Date.parse(b.date) - Date.parse(a.date));
            const res = { at: Date.now(), artists: list.length, items };
            LS.set("cache", res);
            return res;
        })().finally(() => { running = null; });
        return running;
    }
    const cached = () => LS.get("cache", null);

    // "new" = out in the last 30 days and not on screen the last time you opened the page
    const seenAt = () => LS.get("visto", 0);
    const isNew = (r) => Date.parse(r.date) > Date.now() - 30 * 86400000 && !LS.get("vistos", []).includes(r.uri);
    function markAllSeen(items) { LS.set("vistos", items.slice(0, 500).map((r) => r.uri)); LS.set("visto", Date.now()); }

    // background: twice a day, tell me if there's something new
    async function check() {
        const c = cached();
        if (c && Date.now() - c.at < 12 * 3600000) return;
        const res = await scan().catch(() => null);
        if (!res || !seenAt()) return;
        const fresh = res.items.filter((r) => isNew(r));
        if (fresh.length) {
            const top = fresh.find((r) => r.gigi) || fresh.find((r) => r.holo) || fresh[0];
            Spicetify.showNotification(fresh.length === 1
                ? `🎵 estreno: ${top.name} — ${top.artist}`
                : `🎵 ${fresh.length} estrenos nuevos · ${top.name} — ${top.artist}`);
        }
    }

    return { scan, cached, isNew, markAllSeen, seenAt, check, artists, HOLO, isHolo };
})();

(function estrenosAviso() {
    if (!EstrenosGQL.ready() || !Spicetify.Platform?.LibraryAPI || !Spicetify.showNotification) { setTimeout(estrenosAviso, 1000); return; }
    setTimeout(() => Estrenos.check(), 60000);           // a minute after start, then twice a day
    setInterval(() => Estrenos.check(), 3 * 3600000);
})();
