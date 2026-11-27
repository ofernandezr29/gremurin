// estrenos · the «listas» tab: preview / activate / log of the playlist automation (listas.js)
function ListasView() {
    const [active, setActive] = useState(Listas.active());
    const [plan, setPlan] = useState(null);
    const [busy, setBusy] = useState("");
    const [log, setLog] = useState(Listas.log());
    const [opts, setOpts] = useState(() => ({ estrenos: Listas.LS.get("estrenos", true), avisar: Listas.LS.get("avisar", true), descubrir: Listas.LS.get("descubrir", true) }));
    const [disc, setDisc] = useState("");
    useEffect(() => Listas.onProgress((t) => { setDisc(t); if (!t) setLog(Listas.log()); }), []);
    const discover = () => { Listas.descubrir().then(() => { setLog(Listas.log()); preview(); }).catch((e) => setDisc("error: " + e)); };

    const preview = () => { setBusy("mirando tus favoritas…"); Listas.sync({ dry: true }).then((p) => { setPlan(p); setBusy(""); }).catch((e) => setBusy("error: " + e)); };
    const run = () => {
        setBusy("añadiendo…");
        Listas.sync().then((p) => { Listas.setActive(true); setActive(true); setLog(Listas.log()); setBusy(""); preview(); }).catch((e) => setBusy("error: " + e));
    };
    useEffect(() => { preview(); }, []);
    const opt = (k) => { const v = !opts[k]; Listas.LS.set(k, v); setOpts({ ...opts, [k]: v }); if (k === "estrenos") preview(); };
    const chip = (on, label, onClick, title) => h("button", { className: "estrenos-chip" + (on ? " on" : ""), onClick, title }, label);
    const n = plan ? Object.values(plan).reduce((k, p) => k + p.add.length, 0) : 0;

    const card = (kind, cls) => {
        const p = plan?.[kind];
        return h("div", { className: "listas-card " + cls },
            h("div", { className: "listas-card-head" },
                h("b", null, Listas.KINDS[kind].label),
                p?.uri ? h("button", { className: "estrenos-chip", onClick: () => Spicetify.Platform.History.push("/playlist/" + p.uri.split(":")[2]) }, "abrir ↗")
                    : h("span", { className: "estrenos-tag soft" }, "se creará")),
            h("p", { className: "listas-sub" }, p ? `${p.have} canciones ahora · ${p.add.length} por añadir` : "…"),
            p && p.add.length > 0 && h("ul", { className: "listas-list" }, p.add.slice(0, 40).map((x) =>
                h("li", { key: x.uri }, h("span", { className: "estrenos-tag " + (x.from === "estreno" ? "gigi" : x.from === "lista" ? "th" : "soft") }, x.from), " ", h("b", null, x.name), " — ", x.artist))),
            p && p.add.length > 40 && h("p", { className: "listas-sub" }, `y ${p.add.length - 40} más`));
    };

    return h("div", { className: "listas" },
        h("div", { className: "listas-bar" },
            active
                ? h("span", { className: "listas-state on" }, "● automático · " + (Listas.last() ? "última vez " + new Date(Listas.last()).toLocaleString() : "aún no ha corrido"))
                : h("span", { className: "listas-state" }, "○ apagado: mira la vista previa y actívalo"),
            busy ? h("span", { className: "estrenos-prog" }, busy) : [
                !active && h("button", { key: "a", className: "estrenos-chip on", disabled: !plan, onClick: run }, n ? `activar y añadir ${n}` : "activar"),
                active && h("button", { key: "s", className: "estrenos-chip on", onClick: run }, n ? `añadir ${n} ahora` : "sincronizar ahora"),
                active && h("button", { key: "p", className: "estrenos-chip", onClick: () => { Listas.setActive(false); setActive(false); } }, "pausar"),
            ],
            chip(opts.estrenos, "incluir estrenos", () => opt("estrenos"), "también canciones nuevas de la página Estrenos, aunque no estén en favoritas"),
            chip(opts.avisar, "avisarme", () => opt("avisar"), "notificación de Spotify cuando añade algo"),
            chip(opts.descubrir, "descubrir", () => opt("descubrir"), "también toda la discografía de hololive, vocaloid y los círculos de Touhou, no solo tus canciones (una vez al día)"),
            active && opts.descubrir && !disc && h("button", { className: "estrenos-chip", onClick: discover }, "descubrir ahora")),
        disc && h("div", { className: "listas-disc" }, h("b", null, "descubriendo · "), disc),
        Object.keys(Listas.KINDS).some((k) => Listas.LS.get("llena:" + k, false)) && h("p", { className: "listas-sub warn" },
            "una de las listas llegó a 9.900 canciones (Spotify no deja pasar de 10.000): ya no entra más ahí."),
        h("p", { className: "listas-sub" }, "solo añade, nunca quita. si quitas una canción a mano, no vuelve a meterla.",
            opts.descubrir ? " «descubrir» recorre toda la discografía de hololive, vocaloid y los círculos de Touhou; la primera vez tarda un buen rato, luego solo mira lo nuevo." : ""),
        h("div", { className: "listas-grid" }, card("holo", "holo"), card("vocaloid", "voc"), card("touhou", "th")),
        log.length > 0 && h("div", { className: "listas-log" },
            h("h3", null, "lo último que añadió"),
            log.slice(0, 40).map((x, i) => h("div", { key: x.kind + x.uri + i, className: "listas-row" },
                h("span", { className: "estrenos-tag " + ({ holo: "holo", vocaloid: "voc", touhou: "th" }[x.kind] || "soft") }, Listas.KINDS[x.kind]?.label || x.kind),
                h("span", { className: "listas-row-main" }, h("b", null, x.name), " — ", x.artist),
                h("span", { className: "listas-sub" }, new Date(x.at).toLocaleDateString()),
                h("button", { className: "estrenos-chip", title: "quitarla de la lista", onClick: () => Listas.undo(x).then(() => setLog(Listas.log())) }, "deshacer")))));
}
