// estrenos — what's new from the artists you listen to, hololive and vocaloid
// first-class (filters), Gigi's releases always on top. Data: datos.js (extension).
const react = Spicetify.React;
const h = react.createElement;
const { useState, useEffect, useMemo } = react;

const ago = (iso) => {
    const d = Math.round((Date.now() - Date.parse(iso)) / 86400000);
    if (d < 0) return d === -1 ? "mañana" : `en ${-d} días`;
    return d === 0 ? "hoy" : d === 1 ? "ayer" : d < 30 ? `hace ${d} días` : `hace ${Math.round(d / 30)} mes${d >= 45 ? "es" : ""}`;
};
const TYPE = { album: "álbum", single: "single", ep: "EP", compilation: "recopilatorio" };

function Card({ r, fresh }) {
    const id = r.uri.split(":")[2];
    return h("div", { className: "estrenos-card" + (r.gigi ? " gigi" : ""), onClick: () => Spicetify.Platform.History.push("/album/" + id) },
        h("div", { className: "estrenos-cover" },
            r.cover && h("img", { src: r.cover, alt: "", loading: "lazy" }),
            fresh && h("span", { className: "estrenos-new" }, "¡nuevo!"),
            h("button", {
                className: "estrenos-play", title: "reproducir",
                onClick: (e) => { e.stopPropagation(); Spicetify.Player.playUri(r.uri); },
            }, h("svg", { viewBox: "0 0 16 16", width: 16, height: 16, fill: "currentColor" }, h("path", { d: "M3 1.7v12.6a.7.7 0 0 0 1.05.6l10.9-6.3a.7.7 0 0 0 0-1.2L4.05 1.1A.7.7 0 0 0 3 1.7z" })))),
        h("b", { className: "estrenos-name" }, r.name),
        h("span", { className: "estrenos-artist" }, r.artist),
        h("div", { className: "estrenos-tags" },
            r.gigi && h("span", { className: "estrenos-tag gigi" }, "✦ gigi"),
            r.holo && !r.gigi && h("span", { className: "estrenos-tag holo" }, "hololive"),
            r.vocaloid && h("span", { className: "estrenos-tag voc" }, "vocaloid"),
            h("span", { className: "estrenos-tag soft" }, `${TYPE[r.type] || r.type} · ${ago(r.date)}`)));
}

function App() {
    const [data, setData] = useState(() => Estrenos.cached());
    const [prog, setProg] = useState(null);
    const [filter, setFilter] = useState(() => localStorage.getItem("estrenos:filtro") || "todo");
    const [days, setDays] = useState(() => +localStorage.getItem("estrenos:dias") || 60);
    const [tab, setTab] = useState(() => localStorage.getItem("estrenos:tab") || "estrenos");
    const pickTab = (t) => { setTab(t); localStorage.setItem("estrenos:tab", t); };
    // what counted as "new" when you opened the page (marking seen happens right after)
    const [freshSet] = useState(() => new Set((Estrenos.cached()?.items || []).filter((r) => Estrenos.isNew(r)).map((r) => r.uri)));

    const refresh = () => {
        setProg([0, 0]);
        Estrenos.scan({ onProgress: (d, t) => setProg([d, t]) }).then((r) => { setData(r); setProg(null); }).catch(() => setProg(null));
    };
    useEffect(() => {
        if (!data || Date.now() - data.at > 6 * 3600000) refresh();
        return () => { const c = Estrenos.cached(); if (c) Estrenos.markAllSeen(c.items); };
    }, []);
    const pick = (f) => { setFilter(f); localStorage.setItem("estrenos:filtro", f); };
    const pickDays = (d) => { setDays(d); localStorage.setItem("estrenos:dias", String(d)); };

    const items = useMemo(() => {
        const since = Date.now() - days * 86400000;
        const list = (data?.items || []).filter((r) => Date.parse(r.date) >= since)
            .filter((r) => filter === "todo" || (filter === "holo" && r.holo) || (filter === "vocaloid" && r.vocaloid));
        return [...list.filter((r) => r.gigi), ...list.filter((r) => !r.gigi)];
    }, [data, filter, days]);
    const counts = useMemo(() => {
        const since = Date.now() - days * 86400000;
        const l = (data?.items || []).filter((r) => Date.parse(r.date) >= since);
        return { todo: l.length, holo: l.filter((r) => r.holo).length, vocaloid: l.filter((r) => r.vocaloid).length };
    }, [data, days]);

    const chip = (on, label, onClick, extra = "") => h("button", { className: "estrenos-chip" + (on ? " on" : "") + extra, onClick }, label);
    return h("div", { className: "estrenos" },
        h("header", { className: "estrenos-head" },
            h("img", { src: ESTRENOS_GREM, alt: "" }),
            h("div", { className: "estrenos-meta" },
                h("h1", null, "estrenos"),
                h("p", null, data
                    ? `${data.artists} artistas que sigues o escuchas · actualizado ${ago(new Date(data.at).toISOString()).replace("hoy", "hoy")}`
                    : "mirando qué han sacado tus artistas…")),
            h("div", { className: "estrenos-tools" },
                h("div", { className: "estrenos-seg" },
                    chip(tab === "estrenos", "estrenos", () => pickTab("estrenos")),
                    chip(tab === "listas", "listas automáticas", () => pickTab("listas"))),
                tab === "estrenos" && h("div", { className: "estrenos-seg" },
                    chip(filter === "todo", `todo · ${counts.todo}`, () => pick("todo")),
                    chip(filter === "holo", `hololive · ${counts.holo}`, () => pick("holo"), " holo"),
                    chip(filter === "vocaloid", `vocaloid · ${counts.vocaloid}`, () => pick("vocaloid"), " voc")),
                tab === "estrenos" && h("div", { className: "estrenos-seg" },
                    [[14, "2 sem"], [60, "2 meses"], [180, "6 meses"]].map(([d, l]) => h("span", { key: d }, chip(days === d, l, () => pickDays(d))))),
                tab !== "estrenos" ? null : prog ? h("span", { className: "estrenos-prog" }, prog[1] ? `mirando ${prog[0]}/${prog[1]}…` : "preparando…")
                    : chip(false, "↻ actualizar", refresh))),
        tab === "listas" ? h(ListasView, null)
            : prog && !data ? h("div", { className: "estrenos-bar" }, h("div", { style: { width: `${prog[1] ? (100 * prog[0]) / prog[1] : 3}%` } }))
            : !items.length ? h("p", { className: "estrenos-empty" }, "nada nuevo en este rango. prueba con más meses.")
            : h("div", { className: "estrenos-grid" }, items.map((r) => h(Card, { key: r.uri, r, fresh: freshSet.has(r.uri) }))));
}

function render() { return h(App, null); }
