// letras · karaoke: full screen, big cover behind, the line that's playing in
// the middle and grem hopping on the beat (Spotify's own beat grid for the song;
// without it, a gentle bob at the song's tempo, or 100 bpm).
function Karaoke({ track, res, romaji, mode, offset, onClose }) {
    const root = useRef(null);
    const grem = useRef(null);
    const [cur, setCur] = useState(-1);
    const beats = useRef(null);

    useEffect(() => {
        let dead = false;
        beats.current = null;
        Spicetify.getAudioData?.(track.uri)
            .then((a) => {
                if (dead || !a) return;
                beats.current = a.beats?.length ? a.beats.map((b) => [b.start * 1000, b.duration * 1000])
                    : { bpm: a.track?.tempo || 100 };
            })
            .catch(() => {});
        return () => { dead = true; };
    }, [track.uri]);

    // one rAF loop: line index (state, changes rarely) + grem hop (style, every frame)
    useEffect(() => {
        let raf, last = -2, bi = 0;
        const frame = () => {
            const ms = Spicetify.Player.getProgress() + offset + 150;
            const i = LetrasMotor.lineAt(res, ms);
            if (i !== last) { last = i; setCur(i); }
            const playing = Spicetify.Player.isPlaying();
            let phase = 0;
            const b = beats.current;
            if (Array.isArray(b) && b.length) {
                const p = ms - offset - 150;
                if (bi >= b.length || b[bi][0] > p) bi = 0;
                while (bi < b.length - 1 && b[bi + 1][0] <= p) bi++;
                phase = Math.max(0, Math.min(1, (p - b[bi][0]) / b[bi][1]));
            } else {
                const per = 60000 / (b?.bpm || 100);
                phase = ((ms % per) + per) % per / per;
            }
            if (grem.current) {
                const up = playing ? Math.sin(Math.PI * phase) : 0;
                const squash = playing ? Math.max(0, 1 - phase * 6) * 0.12 : 0;   // lands, squishes
                grem.current.style.transform = `translateY(${-up * 26}px) scale(${1 + squash}, ${1 - squash})`;
            }
            raf = requestAnimationFrame(frame);
        };
        raf = requestAnimationFrame(frame);
        return () => cancelAnimationFrame(raf);
    }, [res, offset]);

    useEffect(() => {
        const key = (e) => { if (e.key === "Escape") onClose(); };
        window.addEventListener("keydown", key);
        root.current?.requestFullscreen?.().catch(() => {});
        return () => {
            window.removeEventListener("keydown", key);
            if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
        };
    }, []);
    useEffect(() => {
        const out = () => { if (!document.fullscreenElement) onClose(); };
        document.addEventListener("fullscreenchange", out);
        return () => document.removeEventListener("fullscreenchange", out);
    }, []);

    const text = (i) => {
        const l = res.lines[i];
        if (!l) return null;
        const ro = romaji?.[i];
        if (!l.text) return { main: "♪", sub: "" };
        if (!ro || mode === "original" || ro === l.text) return { main: l.text, sub: "" };
        if (mode === "romaji") return { main: ro, sub: "" };
        return { main: ro, sub: l.text };
    };
    const rows = [-1, 0, 1, 2].map((d) => ({ d, i: cur + d, t: text(cur + d) }));

    // portal to <body>: inside the main view a fixed overlay is clipped to the panel
    return Spicetify.ReactDOM.createPortal(h("div", { ref: root, className: "letras-karaoke", onDoubleClick: onClose },
        track.cover && h("div", { className: "letras-k-bg", style: { backgroundImage: `url(${track.cover})` } }),
        h("div", { className: "letras-k-top" },
            track.cover && h("img", { src: track.cover, alt: "" }),
            h("div", null, h("b", null, track.title), h("span", null, track.artist)),
            h("button", { className: "letras-chip", onClick: onClose }, "salir (esc)")),
        h("div", { className: "letras-k-lines" },
            cur < 0 && h("div", { className: "letras-k-line d0" }, h("div", { className: "letras-k-main" }, "♪ ♪ ♪")),
            rows.map(({ d, i, t }) => t && h("div", {
                key: i, className: `letras-k-line d${d}`,
                onClick: () => res.lines[i]?.t != null && Spicetify.Player.seek(res.lines[i].t),
            },
            h("div", { className: "letras-k-main" }, t.main),
            t.sub && h("div", { className: "letras-k-sub" }, t.sub)))),
        h("img", { ref: grem, className: "letras-k-grem", src: LETRAS_GREM_DESPIERTO, alt: "" })), document.body);
}
