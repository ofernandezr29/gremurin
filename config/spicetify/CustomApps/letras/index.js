// letras — lyrics page for Spotify (spicetify custom app).
// Finds lyrics (Spotify → LRCLIB → NetEase), follows the song line by line and,
// when the song is Japanese, shows it in romaji straight away. Japanese songs
// also get a study mode (furigana, tap a word for its meaning, save it) and
// there's a full-screen karaoke view.
// The engine (LetrasMotor, LetrasFuentes, LetrasRomaji, LetrasLS) is loaded as
// an extension (see manifest), so the bar feed works without this page open.
const react = Spicetify.React;
const h = react.createElement;
const { useState, useEffect, useRef, useCallback, useMemo } = react;

// ── now playing ──────────────────────────────────────────────────────────────
function useTrack() {
    const [t, setT] = useState(() => LetrasMotor.track());
    useEffect(() => {
        const f = () => setT((old) => { const n = LetrasMotor.track(); return n?.uri === old?.uri ? old : n; });
        Spicetify.Player.addEventListener("songchange", f);
        const iv = setInterval(f, 2000);   // the event is sometimes late on startup
        return () => { Spicetify.Player.removeEventListener("songchange", f); clearInterval(iv); };
    }, []);
    return t;
}
function useProgress(active) {
    const [ms, setMs] = useState(() => Spicetify.Player.getProgress());
    useEffect(() => {
        if (!active) return;
        const iv = setInterval(() => setMs(Spicetify.Player.getProgress()), 120);
        return () => clearInterval(iv);
    }, [active]);
    return ms;
}
const mmss = (ms) => { const s = Math.round(ms / 1000); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; };

// ── lyrics + romaji for the current song ─────────────────────────────────────
function useLyrics(track) {
    const [state, setState] = useState({ status: "idle" });
    const [nonce, setNonce] = useState(0);
    const forceRef = useRef(false);

    useEffect(() => {
        if (!track) { setState({ status: "idle" }); return; }
        let dead = false;
        setState({ status: "loading" });
        const force = forceRef.current; forceRef.current = false;
        const show = (res, extra) => !dead && setState({
            status: res.lines.length || res.instrumental ? "ok" : "none",
            res, ja: res.ja, romaji: res.romaji || null, ...extra,
        });
        LetrasMotor.get(track, { force, onLines: (res) => show(res, { romajiBusy: res.ja && !res.romaji }) })
            .then((res) => show(res, { romajiBusy: false }))
            .catch((e) => !dead && setState((s) => s.res
                ? { ...s, romajiBusy: false, romajiError: String(e) }
                : { status: "error", error: String(e) }));
        if (force) window.dispatchEvent(new Event("letras:barra"));
        return () => { dead = true; };
    }, [track?.uri, nonce]);

    const reload = useCallback((force) => { forceRef.current = !!force; setNonce((n) => n + 1); }, []);
    return [state, reload];
}

// ── pieces ───────────────────────────────────────────────────────────────────
function Seg({ value, options, onChange }) {
    return h("div", { className: "letras-seg" }, options.map(([v, label, title]) =>
        h("button", { key: v, title, className: "letras-chip" + (v === value ? " on" : ""), onClick: () => onChange(v) }, label)));
}

function useAutoScroll(cur) {
    const box = useRef(null);
    const userScroll = useRef(0);
    useEffect(() => {
        if (cur < 0 || Date.now() - userScroll.current < 4000) return;
        box.current?.querySelector(`[data-i="${cur}"]`)?.scrollIntoView({ block: "center", behavior: "smooth" });
    }, [cur]);
    return [box, () => (userScroll.current = Date.now()), () => (userScroll.current = 0)];
}

function Lines({ res, romaji, mode, cur }) {
    const [box, onWheel, resetScroll] = useAutoScroll(cur);
    const synced = res.synced;
    const showRo = romaji && mode !== "original";
    const showOrig = !romaji || mode !== "romaji";
    return h("div", { ref: box, className: "letras-lines" + (synced ? " synced" : ""), onWheel },
        res.lines.map((l, i) => {
            const empty = !l.text;
            const cls = "letras-line" + (i === cur ? " cur" : "") + (synced && i < cur ? " past" : "") + (empty ? " gap" : "");
            return h("div", {
                key: i, "data-i": i, className: cls,
                onClick: synced && l.t != null ? () => { Spicetify.Player.seek(l.t); resetScroll(); } : undefined,
            },
            empty ? h("span", { className: "letras-dots" }, "♪")
                : [
                    showRo && h("div", { key: "r", className: "letras-ro" }, romaji[i] || l.text),
                    showOrig && !(showRo && romaji[i] === l.text) && h("div", { key: "o", className: showRo ? "letras-orig small" : "letras-orig" }, l.text),
                ]);
        }));
}

function Search({ track, onPick, onClose }) {
    const [q, setQ] = useState(`${LetrasFuentes.clean(track.title)} ${track.artist.split(",")[0]}`);
    const [hits, setHits] = useState(null);
    const box = useRef(null);
    const run = async () => { setHits("…"); setHits(await LetrasFuentes.search(q, track.duration)); };
    useEffect(() => { box.current?.closest(".letras")?.scrollIntoView({ block: "start" }); run(); }, []);
    return h("div", { ref: box, className: "letras-search" },
        h("div", { className: "letras-search-bar" },
            h("input", {
                value: q, autoFocus: true, placeholder: "título y artista…",
                onChange: (e) => setQ(e.target.value), onKeyDown: (e) => e.key === "Enter" && run(),
            }),
            h("button", { className: "letras-chip on", onClick: run }, "buscar"),
            h("button", { className: "letras-chip", onClick: onClose }, "cerrar")),
        hits === "…" ? h("p", { className: "letras-note" }, "buscando…")
            : !hits ? null
            : !hits.length ? h("p", { className: "letras-note" }, "nada por aquí. prueba con otro título o solo el artista.")
            : h("div", { className: "letras-hits" }, hits.slice(0, 30).map((x) =>
                h("button", { key: x.key, className: "letras-hit" + (Math.abs(x.ms - track.duration) < 4000 ? " near" : ""), onClick: () => onPick(x) },
                    h("span", { className: "letras-tag" }, x.from),
                    h("span", { className: "letras-hit-main" },
                        h("b", null, x.title), h("span", null, [x.artist, x.album].filter(Boolean).join(" · "))),
                    h("span", { className: "letras-hit-side" }, mmss(x.ms), x.synced ? " · sinc" : x.synced === false ? " · texto" : "")))));
}

function Empty({ title, img, children }) {
    return h("div", { className: "letras-empty" },
        h("img", { src: img || LETRAS_GREM, alt: "" }),
        h("h2", null, title), children);
}

// ── page ─────────────────────────────────────────────────────────────────────
function App() {
    const track = useTrack();
    const [state, reload] = useLyrics(track);
    const [mode, setMode] = useState(() => LetrasLS.get("modo", "romaji"));
    const [offset, setOffset] = useState(0);
    const [view, setView] = useState("letra");          // letra | buscar | palabras
    const [karaoke, setKaraoke] = useState(false);
    const [barra, setBarra] = useState(() => LetrasLS.get("barra", true));
    const [nWords, setNWords] = useState(() => LetrasPalabras.all().length);
    const synced = state.status === "ok" && state.res.synced;
    const pos = useProgress(synced && view === "letra");
    const cur = synced ? LetrasMotor.lineAt(state.res, pos + offset + 150) : -1;

    useEffect(() => { setOffset(LetrasMotor.offset(track)); if (view === "buscar") setView("letra"); }, [track?.uri]);
    useEffect(() => LetrasPalabras.listen(() => setNWords(LetrasPalabras.all().length)), []);
    const nudge = (d) => { const v = offset + d; setOffset(v); LetrasLS.set("off:" + track.uri, v); };
    const pickMode = (m) => { setMode(m); LetrasLS.set("modo", m); };
    const toggleBarra = () => { const v = !barra; setBarra(v); LetrasLS.set("barra", v); window.dispatchEvent(new Event("letras:barra")); };

    if (view === "palabras") return h("div", { className: "letras" }, h(Palabras, { onClose: () => setView("letra") }));
    if (!track) return h("div", { className: "letras" }, h(Empty, { title: "pon algo de música" }));

    const ja = state.status === "ok" && state.ja;
    const modes = [["romaji", "romaji"], ["ambos", "ambos"], ["original", "原文"], ["estudio", "estudio", "furigana, toca una palabra para ver qué significa"]];
    const lineMode = ja ? mode : "original";

    const head = h("header", { className: "letras-head" },
        track.cover && h("img", { className: "letras-cover", src: track.cover, alt: "" }),
        h("div", { className: "letras-meta" },
            h("h1", null, track.title),
            h("p", null, track.artist),
            h("div", { className: "letras-tags" },
                state.res?.source && h("span", { className: "letras-tag" }, state.res.source),
                state.status === "ok" && h("span", { className: "letras-tag soft" }, state.res.synced ? "sincronizada" : "sin tiempos"),
                ja && h("span", { className: "letras-tag pink" }, state.romajiBusy ? "romanizando…" : "日本語 → romaji"))),
        h("div", { className: "letras-tools" },
            ja && h(Seg, { value: mode, onChange: pickMode, options: modes }),
            synced && h("div", { className: "letras-seg", title: "adelantar / retrasar la letra" },
                h("button", { className: "letras-chip", onClick: () => nudge(-250) }, "−"),
                h("span", { className: "letras-off" }, (offset > 0 ? "+" : "") + (offset / 1000).toFixed(2) + "s"),
                h("button", { className: "letras-chip", onClick: () => nudge(250) }, "+")),
            h("div", { className: "letras-seg" },
                synced && h("button", { className: "letras-chip", title: "pantalla completa", onClick: () => setKaraoke(true) }, "karaoke"),
                h("button", { className: "letras-chip" + (barra ? " on" : ""), title: "la línea que suena, en la barra de arriba", onClick: toggleBarra }, "en la barra"),
                h("button", { className: "letras-chip", onClick: () => setView("palabras") }, `palabras${nWords ? " · " + nWords : ""}`)),
            h("div", { className: "letras-seg" },
                h("button", { className: "letras-chip", onClick: () => setView(view === "buscar" ? "letra" : "buscar") }, "buscar otra"),
                h("button", { className: "letras-chip", title: "volver a buscar", onClick: () => { LetrasMotor.forget(track); reload(true); } }, "↻"))));

    let body;
    if (view === "buscar") {
        body = h(Search, {
            track, onClose: () => setView("letra"),
            onPick: async (hit) => {
                setView("letra");
                await LetrasFuentes.choose(track, hit);
                LetrasMotor.drop(track);
                reload(false);
                window.dispatchEvent(new Event("letras:barra"));
            },
        });
    } else if (state.status === "loading" || state.status === "idle") {
        body = h("p", { className: "letras-note big" }, "buscando la letra…");
    } else if (state.status === "error") {
        body = h(Empty, { title: "algo falló buscando la letra" }, h("p", null, state.error));
    } else if (state.status === "none") {
        body = h(Empty, { title: "no encontré letra para esta canción" },
            h("p", null, "busqué en Spotify, LRCLIB y NetEase."),
            h("button", { className: "letras-chip on", onClick: () => setView("buscar") }, "buscar a mano"));
    } else if (state.res.instrumental) {
        body = h(Empty, { title: "♪ instrumental ♪" });
    } else if (lineMode === "estudio") {
        body = h(StudyLines, { res: state.res, romaji: state.romaji, cur, track });
    } else {
        body = [
            state.romajiError && h("p", { key: "e", className: "letras-note" }, "no pude romanizar: " + state.romajiError),
            h(Lines, { key: "l", res: state.res, romaji: state.romaji, mode: lineMode, cur }),
        ];
    }
    return h("div", { className: "letras" }, head, body,
        karaoke && state.res && h(Karaoke, {
            track, res: state.res, romaji: state.romaji, mode: lineMode === "estudio" ? "ambos" : lineMode,
            offset, onClose: () => setKaraoke(false),
        }));
}

function render() {
    return h(App, null);
}

// handy from devtools: LetrasDebug.motor.get(LetrasDebug.motor.track())
window.LetrasDebug = { get motor() { return LetrasMotor; }, get fuentes() { return LetrasFuentes; }, get palabras() { return LetrasPalabras; } };
