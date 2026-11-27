// letras · estudio: furigana over the kanji, tap a word to see what it means
// (jisho.org) and save it; "palabras" lists what you saved and quizzes you
// (Leitner boxes: a word you know comes back after 1, 3, 7, 14, 30 days).

// ── saved words ──────────────────────────────────────────────────────────────
const LetrasPalabras = (() => {
    const KEY = "palabras";
    const DAYS = [0, 1, 3, 7, 14, 30];
    const subs = new Set();
    const all = () => LetrasLS.get(KEY, []);
    const save = (list) => { LetrasLS.set(KEY, list); subs.forEach((f) => f()); };
    const has = (w) => all().some((x) => x.w === w);
    function add(entry) {
        if (has(entry.w)) return;
        save([{ ...entry, box: 0, due: Date.now(), added: Date.now() }, ...all()]);
    }
    const remove = (w) => save(all().filter((x) => x.w !== w));
    function grade(w, knew) {
        save(all().map((x) => {
            if (x.w !== w) return x;
            const box = knew ? Math.min(DAYS.length - 1, (x.box || 0) + 1) : 0;
            return { ...x, box, due: Date.now() + DAYS[box] * 86400000 };
        }));
    }
    const due = () => all().filter((x) => (x.due || 0) <= Date.now());
    const listen = (f) => { subs.add(f); return () => subs.delete(f); };
    return { all, add, remove, has, grade, due, listen };
})();

// ── dictionary (jisho.org, through Spotify's request proxy) ──────────────────
const LetrasDiccionario = (() => {
    const mem = new Map();
    async function lookup(word) {
        if (mem.has(word)) return mem.get(word);
        const p = Spicetify.CosmosAsync.get("https://jisho.org/api/v1/search/words?keyword=" + encodeURIComponent(word))
            .then((r) => (r?.data || []).slice(0, 3).map((d) => ({
                word: d.japanese?.[0]?.word || d.japanese?.[0]?.reading || word,
                reading: d.japanese?.[0]?.reading || "",
                readings: (d.japanese || []).map((j) => j.reading).filter(Boolean),
                jlpt: (d.jlpt || [])[0]?.replace("jlpt-", "").toUpperCase() || "",
                common: !!d.is_common,
                senses: (d.senses || []).slice(0, 3).map((s) => ({
                    pos: (s.parts_of_speech || []).join(", "),
                    en: (s.english_definitions || []).join("; "),
                })),
            })))
            .catch(() => null);
        mem.set(word, p);
        const r = await p;
        if (!r) mem.delete(word);
        return r;
    }
    return { lookup };
})();

// ── study view ───────────────────────────────────────────────────────────────
function StudyLines({ res, romaji, cur, track }) {
    const [toks, setToks] = useState(null);
    const [pick, setPick] = useState(null);     // { tok, line }
    const [box, onWheel] = useAutoScroll(cur);

    useEffect(() => {
        let dead = false;
        setToks(null);
        Promise.all(res.lines.map((l) => (l.text ? LetrasMotor.tokens(l.text) : []))).then((t) => !dead && setToks(t));
        return () => { dead = true; };
    }, [res]);

    if (!toks) return h("p", { className: "letras-note big" }, "preparando furigana…");
    return h("div", { className: "letras-study-wrap" },
        h("div", { ref: box, className: "letras-lines study" + (res.synced ? " synced" : ""), onWheel },
            res.lines.map((l, i) => {
                const empty = !l.text;
                const cls = "letras-line" + (i === cur ? " cur" : "") + (res.synced && i < cur ? " past" : "") + (empty ? " gap" : "");
                return h("div", { key: i, "data-i": i, className: cls },
                    empty ? h("span", { className: "letras-dots" }, "♪") : [
                        h("div", { key: "j", className: "letras-jp" },
                            res.synced && l.t != null && h("button", {
                                className: "letras-seek", title: "ir a esta línea", onClick: () => Spicetify.Player.seek(l.t),
                            }, "▶"),
                            toks[i].map((t, k) => {
                                const parts = LetrasMotor.ruby(t.s, t.read);
                                const inner = parts.map(([txt, rt], j) => rt
                                    ? h("ruby", { key: j }, txt, h("rt", null, rt))
                                    : h("span", { key: j }, txt));
                                if (!t.word) return h("span", { key: k, className: "letras-tok" }, inner);
                                const saved = LetrasPalabras.has(t.base);
                                return h("span", {
                                    key: k,
                                    className: "letras-tok word" + (pick?.tok === t ? " on" : "") + (saved ? " saved" : ""),
                                    onClick: () => setPick(pick?.tok === t ? null : { tok: t, line: l.text, ro: romaji?.[i] }),
                                }, inner);
                            })),
                        romaji?.[i] && romaji[i] !== l.text && h("div", { key: "r", className: "letras-orig small" }, romaji[i]),
                    ]);
            })),
        pick && h(WordCard, { key: pick.tok.base + pick.line, pick, track, onClose: () => setPick(null) }));
}

function WordCard({ pick, track, onClose }) {
    const { tok } = pick;
    const [hits, setHits] = useState(undefined);
    const [, bump] = useState(0);
    useEffect(() => LetrasPalabras.listen(() => bump((n) => n + 1)), []);
    useEffect(() => {
        let dead = false;
        LetrasDiccionario.lookup(tok.base).then((r) => !dead && setHits(r));
        return () => { dead = true; };
    }, [tok.base]);
    // the entry (and reading) that matches how it's read in the song: 吐いて is はく, not つく
    const first = tok.read?.[0];
    const best = (first && hits?.find((x) => x.readings.some((r) => LetrasMotor.toHira(r)[0] === first))) || hits?.[0];
    const reading = (first && best?.readings.find((r) => LetrasMotor.toHira(r)[0] === first)) || best?.reading || tok.read;
    const saved = LetrasPalabras.has(tok.base);
    const save = () => LetrasPalabras.add({
        w: tok.base, r: reading, ro: LetrasRomaji.kana(reading || tok.read),
        en: best ? best.senses.map((s) => s.en).slice(0, 2).join(" · ") : "",
        line: pick.line, song: `${track.title} — ${track.artist}`, uri: track.uri,
    });
    return h("aside", { className: "letras-card" },
        h("button", { className: "letras-card-x", onClick: onClose, title: "cerrar" }, "×"),
        h("div", { className: "letras-card-word" },
            h("ruby", null, tok.base, reading && reading !== tok.base && h("rt", null, reading))),
        h("div", { className: "letras-card-ro" }, LetrasRomaji.kana(reading || tok.read),
            tok.base !== tok.s && h("span", { className: "letras-card-form" }, ` · en la canción: ${tok.s}`)),
        h("div", { className: "letras-tags" },
            best?.jlpt && h("span", { className: "letras-tag" }, best.jlpt),
            best?.common && h("span", { className: "letras-tag soft" }, "común"),
            tok.pos && h("span", { className: "letras-tag soft" }, tok.pos)),
        hits === undefined ? h("p", { className: "letras-note" }, "buscando en el diccionario…")
            : !hits?.length ? h("p", { className: "letras-note" }, "jisho no la conoce (¿nombre propio o palabra inventada?)")
            : h("ol", { className: "letras-senses" }, best.senses.map((s, i) =>
                h("li", { key: i }, h("span", { className: "letras-pos" }, s.pos), s.en))),
        h("p", { className: "letras-card-line" }, "«", pick.line, "»"),
        h("div", { className: "letras-seg" },
            saved ? h("button", { className: "letras-chip", onClick: () => LetrasPalabras.remove(tok.base) }, "✓ guardada · quitar")
                : h("button", { className: "letras-chip on", onClick: save }, "guardar palabra"),
            h("a", { className: "letras-chip", href: "https://jisho.org/search/" + encodeURIComponent(tok.base), target: "_blank" }, "jisho ↗")));
}

// ── saved words + review ─────────────────────────────────────────────────────
function Palabras({ onClose }) {
    const [list, setList] = useState(LetrasPalabras.all);
    const [quiz, setQuiz] = useState(null);     // queue of words
    const [flip, setFlip] = useState(false);
    useEffect(() => LetrasPalabras.listen(() => setList(LetrasPalabras.all())), []);
    const due = list.filter((x) => (x.due || 0) <= Date.now());

    const exportTsv = () => {
        const tsv = list.map((x) => [x.w, x.r, x.ro, x.en, x.line, x.song].map((v) => (v || "").replace(/\t|\n/g, " ")).join("\t")).join("\n");
        Spicetify.Platform.ClipboardAPI?.copy(tsv);
        Spicetify.showNotification(`${list.length} palabras copiadas (TSV, sirve para Anki)`);
    };

    const head = h("header", { className: "letras-head" },
        h("img", { className: "letras-cover", src: LETRAS_GREM_DESPIERTO, alt: "" }),
        h("div", { className: "letras-meta" },
            h("h1", null, "mis palabras"),
            h("p", null, list.length ? `${list.length} guardadas · ${due.length} para repasar hoy` : "aún ninguna: en una canción en japonés, modo «estudio», toca una palabra")),
        h("div", { className: "letras-tools" },
            h("div", { className: "letras-seg" },
                due.length > 0 && !quiz && h("button", { className: "letras-chip on", onClick: () => { setQuiz(due.map((x) => x.w)); setFlip(false); } }, `repasar (${due.length})`),
                list.length > 0 && h("button", { className: "letras-chip", onClick: exportTsv }, "copiar para Anki"),
                h("button", { className: "letras-chip", onClick: onClose }, "volver a la letra"))));

    if (quiz) {
        const w = list.find((x) => x.w === quiz[0]);
        if (!w) return [head, h(Empty, { key: "fin", title: "¡repaso hecho!", img: LETRAS_GREM_DESPIERTO },
            h("button", { className: "letras-chip on", onClick: () => setQuiz(null) }, "vale"))];
        const next = (knew) => { LetrasPalabras.grade(w.w, knew); setQuiz(knew ? quiz.slice(1) : [...quiz.slice(1), w.w]); setFlip(false); };
        return [head, h("div", { key: "q", className: "letras-quiz" },
            h("p", { className: "letras-note" }, `quedan ${quiz.length}`),
            h("div", { className: "letras-quiz-word" }, w.w),
            flip ? [
                h("div", { key: "r", className: "letras-quiz-read" }, w.r, " · ", w.ro),
                h("div", { key: "e", className: "letras-quiz-en" }, w.en || "—"),
                h("p", { key: "l", className: "letras-card-line" }, "«", w.line, "» — ", w.song),
                h("div", { key: "b", className: "letras-seg center" },
                    h("button", { className: "letras-chip", onClick: () => next(false) }, "otra vez"),
                    h("button", { className: "letras-chip on", onClick: () => next(true) }, "me la sé")),
            ] : h("button", { className: "letras-chip on big", onClick: () => setFlip(true) }, "ver lectura y significado"))];
    }

    return [head, h("div", { key: "l", className: "letras-words" }, list.map((x) =>
        h("div", { key: x.w, className: "letras-word" },
            h("div", { className: "letras-word-jp" }, h("ruby", null, x.w, x.r && x.r !== x.w && h("rt", null, x.r))),
            h("div", { className: "letras-word-main" },
                h("b", null, x.ro, x.en ? " — " + x.en : ""),
                h("span", null, "«", x.line, "» · ", x.song)),
            h("span", { className: "letras-tag soft" }, ["nueva", "1d", "3d", "7d", "14d", "30d"][x.box || 0]),
            h("button", { className: "letras-chip", title: "quitar", onClick: () => LetrasPalabras.remove(x.w) }, "×"))))];
}
