/**
 * @name KotobaFurigana
 * @author shadow33
 * @version 1.0.0
 * @description Furigana (o rōmaji) sobre el japonés de los mensajes, con kuromoji en local. Clic en una palabra: lectura, significado (curso de Kotoba o jisho.org) y botón para mandarla a «Mis palabras» de Kotoba. Lo que ya dominas en Kotoba se queda sin furigana.
 * @source ~/Proyectos/gremurin/config/betterdiscord — GENERADO por scripts/make-bd-plugins.py desde src/KotobaFurigana.src.js
 */
"use strict";

const fs = require("fs");
const path = require("path");

const HOME = process.env.HOME;
const KOTOBA = path.join(process.env.XDG_DATA_HOME || path.join(HOME, ".local/share"), "kotoba");
const DICT = path.join(KOTOBA, "kuromoji");
const MIAS = path.join(KOTOBA, "mis-palabras.json");
const CONOCIDAS = path.join(KOTOBA, "conocidas.json");
const DICT_FILES = ["base", "cc", "check", "tid", "tid_map", "tid_pos", "unk", "unk_char", "unk_compat", "unk_invoke", "unk_map", "unk_pos"];
const DICT_URL = "https://cdn.jsdelivr.net/npm/kuromoji@0.1.2/dict/";

// dictionary reads for the patched kuromoji loader (sync, from disk)
function __kfLoad(url) {
    return fs.readFileSync(path.join(DICT, path.basename(url)), null);
}

const kuromoji = (function () {
    var window = {};
    /*@@KUROMOJI@@*/
    return window.kuromoji;
})();

const KFRomaji = (function () {
    var __kf_root = {};
    /*@@ROMAJI@@*/
    return __kf_root.LetrasRomaji;
})();

const DEFAULTS = {
    modo: "furigana",       // furigana | romaji | apagado
    ocultarDominadas: true, // sin furigana en lo que ya tienes «asentado»/«dominado» en Kotoba
    soloConKana: true,      // solo mensajes con kana (los de solo kanji pueden ser chino)
    tam: 55,                // % del tamaño del furigana
};
const DOMINADAS = new Set(["asentado", "dominado"]);

const JA = /[぀-ヿ一-鿿々〆ヵヶ]/;
const KANA = /[ぁ-ゖァ-ヺ]/;
const KANJI = /[一-鿿々〆ヵヶ]/;
const toHira = (s) => (s || "").replace(/[ァ-ヶ]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0x60));

// "見える"/"みえる" → [["見","み"],["える",""]]: furigana only over the kanji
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

const POS_ES = { 名詞: "sustantivo", 動詞: "verbo", 形容詞: "adjetivo", 副詞: "adverbio", 助詞: "partícula", 助動詞: "auxiliar",
    連体詞: "adnominal", 接続詞: "conjunción", 感動詞: "interjección", 接頭詞: "prefijo", 記号: "símbolo", フィラー: "muletilla" };

const CSS = `
ruby.kf-w { ruby-position: over; cursor: pointer; border-radius: 3px; }
ruby.kf-w:hover, span.kf-w:hover { background: color-mix(in srgb, var(--g-orange, #fb9a2c) 25%, transparent); }
span.kf-w { cursor: pointer; border-radius: 3px; }
.kf-w rt { font-size: var(--kf-rt, 55%); opacity: .85; user-select: none; color: var(--g-orange2, var(--text-muted)); font-family: var(--g-read, inherit); }
.kf-line.kf-romaji .kf-ro { display:block; font-size: 85%; opacity:.75; color: var(--g-orange2, var(--text-muted)); user-select:text; }
.kf-card { position: fixed; z-index: 1003; width: 300px; padding: 12px 14px; border-radius: 12px;
  background: var(--g-bg1, var(--background-base-low, #2b2d31)); color: var(--g-cream, var(--text-default, #dbdee1));
  border: 2px solid var(--g-orange, #fb9a2c); box-shadow: 4px 4px 0 var(--g-ink, #000); font-family: var(--g-read, inherit); }
.kf-card .kf-big { font-size: 30px; line-height: 1.1; font-weight: 600; }
.kf-card .kf-rd { font-size: 15px; color: var(--g-orange2, #ffc06a); margin-top: 2px; }
.kf-card .kf-meta { font-size: 12px; opacity: .7; margin-top: 4px; }
.kf-card .kf-es { margin-top: 8px; font-size: 14px; line-height: 1.35; }
.kf-card .kf-es i { opacity: .7; }
.kf-card .kf-row { display: flex; gap: 6px; margin-top: 10px; flex-wrap: wrap; }
.kf-card button { padding: 4px 10px; border-radius: 9px; cursor: pointer; font: 700 12px var(--g-font, inherit);
  border: 2px solid var(--g-ink, #111); background: var(--g-yellow, #ffcf3f); color: var(--g-ink, #111); box-shadow: 2px 2px 0 var(--g-orange, #fb9a2c); }
.kf-card button.sec { background: var(--g-bg3, #3a3c42); color: inherit; box-shadow: none; }
.kf-card button:disabled { opacity: .55; cursor: default; }
.kf-chip { display:inline-block; padding: 1px 7px; border-radius: 8px; font-size: 11px; font-weight: 700; margin-left: 6px;
  background: var(--g-lime, #a8d672); color: var(--g-ink, #111); vertical-align: middle; }
`;

module.exports = class KotobaFurigana {
    constructor(meta) {
        this.meta = meta;
        this.api = new BdApi(meta.name);
        this.orig = new WeakMap();      // text node → { text, span }
        this.jisho = new Map();
    }

    get settings() { return Object.assign({}, DEFAULTS, this.api.Data.load("settings") || {}); }

    start() {
        this.s = this.settings;
        this.api.DOM.addStyle("kotoba-furigana", CSS + `:root{--kf-rt:${this.s.tam}%}`);
        this.loadKotoba();
        this.queue = new Set();
        this.observer = new MutationObserver((muts) => {
            for (const m of muts) {
                if (m.type === "characterData") { this.queueNode(m.target.parentElement); continue; }
                for (const n of m.addedNodes) if (n.nodeType === 1 || n.nodeType === 3) this.queueNode(n.nodeType === 3 ? n.parentElement : n);
            }
            this.flushSoon();
        });
        this.observer.observe(document.body, { childList: true, subtree: true, characterData: true });
        this.onClick = (e) => {
            const w = e.target.closest?.(".kf-w");
            if (w) { e.preventDefault(); e.stopPropagation(); this.showCard(w); return; }
            if (this.card && !this.card.contains(e.target)) this.closeCard();
        };
        this.onKey = (e) => { if (e.key === "Escape" && this.card) { this.closeCard(); e.stopPropagation(); } };
        document.addEventListener("click", this.onClick, true);
        document.addEventListener("keydown", this.onKey, true);
        this.unpatch = BdApi.ContextMenu.patch("message", (tree, props) => {
            const msg = props?.message;
            if (!msg?.content || !JA.test(msg.content)) return;
            let kids = tree?.props?.children;
            if (!Array.isArray(kids)) kids = kids?.props?.children;
            if (!Array.isArray(kids)) return;
            kids.splice(Math.max(0, kids.length - 1), 0, BdApi.ContextMenu.buildItem({ type: "submenu", label: "Kotoba", id: "kotoba", items: [
                { label: "Añadir sus palabras a Kotoba", id: "kotoba-add-all", action: () => this.addAll(msg.content) },
                { label: this.s.modo === "romaji" ? "Ver furigana" : "Ver rōmaji", id: "kotoba-mode",
                  action: () => this.setMode(this.s.modo === "romaji" ? "furigana" : "romaji") },
                { label: this.s.modo === "apagado" ? "Encender" : "Apagar furigana", id: "kotoba-off",
                  action: () => this.setMode(this.s.modo === "apagado" ? "furigana" : "apagado") },
            ] }));
        });
        if (this.s.modo !== "apagado") this.scanAll();
    }

    stop() {
        this.observer?.disconnect();
        this.unpatch?.();
        document.removeEventListener("click", this.onClick, true);
        document.removeEventListener("keydown", this.onKey, true);
        this.closeCard();
        this.unrenderAll();
        this.api.DOM.removeStyle("kotoba-furigana");
    }

    setMode(modo) {
        this.api.Data.save("settings", Object.assign(this.settings, { modo }));
        this.s = this.settings;
        this.unrenderAll();
        if (modo !== "apagado") this.scanAll();
    }

    // ── Kotoba bridge ─────────────────────────────────────────────────────
    loadKotoba() {
        let m = 0;
        try { m = fs.statSync(CONOCIDAS).mtimeMs; } catch {}
        if (m === this.kotobaM) return;
        this.kotobaM = m;
        let d = {};
        try { d = JSON.parse(fs.readFileSync(CONOCIDAS, "utf8")); } catch {}
        this.etapas = d.palabras || {};
        this.dic = d.diccionario || {};
        this.mias = new Set(this.readMias().map((w) => w.jp));
    }

    readMias() {
        try { const v = JSON.parse(fs.readFileSync(MIAS, "utf8")); return Array.isArray(v) ? v : []; } catch { return []; }
    }

    addWords(words) {
        const list = this.readMias();
        const have = new Set(list.map((w) => w.jp));
        let n = 0;
        for (const w of words) {
            if (!w.jp || have.has(w.jp)) continue;
            list.push({ jp: w.jp, rd: w.rd || w.jp, es: w.es || "", fuente: "discord", añadida: Math.floor(Date.now() / 1000) });
            have.add(w.jp);
            n++;
        }
        if (n) {
            fs.mkdirSync(KOTOBA, { recursive: true });
            fs.writeFileSync(MIAS + ".tmp", JSON.stringify(list, null, 1));
            fs.renameSync(MIAS + ".tmp", MIAS);
        }
        this.mias = have;
        return n;
    }

    async addAll(text) {
        const tk = await this.tokenizer().catch(() => null);
        if (!tk) return;
        const words = [];
        for (const t of tk.tokenize(text.normalize("NFKC"))) {
            if (!/^(名詞|動詞|形容詞|副詞)$/.test(t.pos) || !KANJI.test(t.surface_form) || /^(数|代名詞|非自立)$/.test(t.pos_detail_1)) continue;
            const base = t.basic_form && t.basic_form !== "*" ? t.basic_form : t.surface_form;
            if (DOMINADAS.has(this.etapas[base])) continue;
            words.push({ jp: base, rd: this.reading(base, t), es: (this.dic[base] || [])[1] || "" });
        }
        // course meaning first, jisho.org (English) for the rest
        await Promise.all(words.filter((w) => !w.es).map(async (w) => { w.es = await this.lookup(w.jp); }));
        const n = this.addWords(words);
        BdApi.UI.showToast(n ? `${n} palabra${n > 1 ? "s" : ""} a «Mis palabras» de Kotoba` : "Nada nuevo que añadir", { type: n ? "success" : "info" });
    }

    reading(base, t) {
        if (this.dic[base]?.[0]) return this.dic[base][0];
        if (base === t.surface_form && t.reading && t.reading !== "*") return toHira(t.reading);
        try {
            const bt = this.tk?.tokenize(base);
            if (bt?.length === 1 && bt[0].reading && bt[0].reading !== "*") return toHira(bt[0].reading);
        } catch {}
        return toHira(t.reading && t.reading !== "*" ? t.reading : base);
    }

    // ── tokenizer (lazy; the dictionary is 18 MB) ─────────────────────────
    tokenizer() {
        if (this.tkPromise) return this.tkPromise;
        this.tkPromise = (async () => {
            await this.ensureDict();
            return await new Promise((res, rej) => kuromoji.builder({ dicPath: DICT + "/" }).build((err, tk) => err ? rej(err) : res(tk)));
        })().then((tk) => (this.tk = tk), (e) => {
            this.tkPromise = null;
            console.error("[KotobaFurigana]", e);
            BdApi.UI.showToast("KotobaFurigana: no he podido cargar el diccionario (" + (e.message || e) + ")", { type: "error" });
            throw e;
        });
        return this.tkPromise;
    }

    async ensureDict() {
        const missing = DICT_FILES.filter((f) => !fs.existsSync(path.join(DICT, f + ".dat.gz")));
        if (!missing.length) return;
        BdApi.UI.showToast("KotobaFurigana: descargando el diccionario japonés (18 MB, solo la primera vez)…", { type: "info" });
        fs.mkdirSync(DICT, { recursive: true });
        for (const f of missing) {
            const r = await BdApi.Net.fetch(DICT_URL + f + ".dat.gz");
            if (!r.ok) throw new Error("HTTP " + r.status + " en " + f);
            fs.writeFileSync(path.join(DICT, f + ".dat.gz.part"), new Uint8Array(await r.arrayBuffer()));
            fs.renameSync(path.join(DICT, f + ".dat.gz.part"), path.join(DICT, f + ".dat.gz"));
        }
    }

    // ── finding Japanese in the chat ──────────────────────────────────────
    scanAll() {
        document.querySelectorAll('[id^="message-content-"]').forEach((el) => this.queue.add(el));
        this.flushSoon();
    }

    queueNode(el) {
        if (!el || this.s.modo === "apagado") return;
        if (el.closest?.(".kf-line, .kf-card")) return;
        const content = el.closest?.('[id^="message-content-"]');
        if (content) { this.queue.add(content); return; }
        if (el.querySelectorAll) el.querySelectorAll('[id^="message-content-"]').forEach((c) => this.queue.add(c));
    }

    flushSoon() {
        if (this.flushing || !this.queue.size) return;
        this.flushing = true;
        requestAnimationFrame(() => this.flush().finally(() => { this.flushing = false; if (this.queue.size) this.flushSoon(); }));
    }

    async flush() {
        const els = [...this.queue].filter((e) => e.isConnected);
        this.queue.clear();
        const todo = els.filter((e) => JA.test(e.textContent) && (!this.s.soloConKana || KANA.test(e.textContent)));
        if (!todo.length) return;
        let tk;
        try { tk = await this.tokenizer(); } catch { return; }
        this.loadKotoba();
        for (const el of todo) this.render(el, tk);
    }

    textNodes(el) {
        const out = [];
        const walk = document.createTreeWalker(el, NodeFilter.SHOW_TEXT, {
            acceptNode: (n) => {
                const p = n.parentElement;
                if (!n.nodeValue || !JA.test(n.nodeValue)) return NodeFilter.FILTER_REJECT;
                if (p?.closest("code, pre, a, .kf-line, [class*='timestamp'], [class*='mention'], [class*='emoji']")) return NodeFilter.FILTER_REJECT;
                return NodeFilter.FILTER_ACCEPT;
            },
        });
        while (walk.nextNode()) out.push(walk.currentNode);
        return out;
    }

    // React owns the text node: we keep it where it is (emptied) and put our copy right before it,
    // so React can still update/remove it. If React writes new text into it we redo our copy.
    render(el, tk) {
        for (const node of this.textNodes(el)) {
            const text = node.nodeValue;
            const prev = this.orig.get(node);
            prev?.span.remove();
            const span = this.build(text, tk);
            this.orig.set(node, { text, span });
            node.parentNode.insertBefore(span, node);
            node.nodeValue = "";
        }
    }

    unrenderAll() {
        document.querySelectorAll(".kf-line").forEach((span) => {
            const node = span.nextSibling;
            const o = node && this.orig.get(node);
            if (o && node.nodeValue === "") node.nodeValue = o.text;
            span.remove();
        });
    }

    build(text, tk) {
        const line = document.createElement("span");
        line.className = "kf-line";
        const toks = tk.tokenize(text);
        if (this.s.modo === "romaji") {
            line.classList.add("kf-romaji");
            const jp = document.createElement("span");
            for (const t of toks) jp.appendChild(this.word(t, false));
            const ro = document.createElement("span");
            ro.className = "kf-ro";
            ro.textContent = KFRomaji.line(tk, text);
            line.append(jp, ro);
            return line;
        }
        for (const t of toks) line.appendChild(this.word(t, true));
        return line;
    }

    word(t, furi) {
        const s = t.surface_form;
        const isWord = JA.test(s) && !/^(記号)$/.test(t.pos);
        if (!isWord) return document.createTextNode(s);
        const base = t.basic_form && t.basic_form !== "*" ? t.basic_form : s;
        const read = t.reading && t.reading !== "*" ? toHira(t.reading) : "";
        const known = this.s.ocultarDominadas && (DOMINADAS.has(this.etapas[base]) || DOMINADAS.has(this.etapas[s]));
        let el;
        if (furi && KANJI.test(s) && read && !known) {
            el = document.createElement("ruby");
            for (const [a, b] of ruby(s, read)) {
                el.appendChild(document.createTextNode(a));
                const rt = document.createElement("rt");
                rt.textContent = b;
                el.appendChild(rt);
            }
        } else {
            el = document.createElement("span");
            el.textContent = s;
        }
        el.classList.add("kf-w");
        el.dataset.s = s;
        el.dataset.b = base;
        el.dataset.r = read;
        el.dataset.p = t.pos;
        el.dataset.p1 = t.pos_detail_1 || "";
        return el;
    }

    // ── the word card ─────────────────────────────────────────────────────
    closeCard() { this.card?.remove(); this.card = null; }

    showCard(w) {
        this.closeCard();
        const { s, b, r, p, p1 } = w.dataset;
        const card = document.createElement("div");
        card.className = "kf-card";
        const big = document.createElement("div");
        big.className = "kf-big";
        big.textContent = b;
        const etapa = this.etapas[b] || this.etapas[s];
        if (etapa) { const c = document.createElement("span"); c.className = "kf-chip"; c.textContent = "Kotoba: " + etapa; big.appendChild(c); }
        const rd = document.createElement("div");
        rd.className = "kf-rd";
        const baseRead = b === s ? r : this.reading(b, { surface_form: s, reading: r });
        rd.textContent = [baseRead, KFRomaji.kana(baseRead).replace(/\u0000/g, "")].filter(Boolean).join(" · ");
        const meta = document.createElement("div");
        meta.className = "kf-meta";
        meta.textContent = [POS_ES[p] || p, b !== s ? `en el mensaje: ${s}` : ""].filter(Boolean).join(" · ");
        const es = document.createElement("div");
        es.className = "kf-es";
        const fromCourse = this.dic[b] || this.dic[s];
        if (fromCourse) es.textContent = fromCourse[1];
        else { es.innerHTML = "<i>buscando en jisho.org…</i>"; this.lookup(b).then((m) => { es.textContent = m || "Sin resultados en jisho.org"; if (m) card.dataset.en = m; }); }
        const row = document.createElement("div");
        row.className = "kf-row";
        const add = document.createElement("button");
        const inMias = this.mias.has(b);
        add.textContent = inMias ? "Ya está en Mis palabras" : "+ Mis palabras (Kotoba)";
        add.disabled = inMias || !!etapa;
        if (etapa) add.textContent = "Ya la estudias en Kotoba";
        add.onclick = () => {
            const meaning = fromCourse?.[1] || card.dataset.en || "";
            this.addWords([{ jp: b, rd: baseRead, es: meaning }]);
            add.textContent = "Añadida ✓"; add.disabled = true;
        };
        const jisho = document.createElement("button");
        jisho.className = "sec";
        jisho.textContent = "jisho.org";
        jisho.onclick = () => {
            const a = document.createElement("a");
            a.href = "https://jisho.org/search/" + encodeURIComponent(b); a.target = "_blank"; a.rel = "noreferrer";
            document.body.appendChild(a); a.click(); a.remove();
        };
        row.append(add, jisho);
        card.append(big, rd, meta, es, row);
        document.body.appendChild(card);
        const wr = w.getBoundingClientRect(), cr = card.getBoundingClientRect();
        card.style.left = Math.max(8, Math.min(innerWidth - cr.width - 8, wr.left)) + "px";
        card.style.top = (wr.bottom + cr.height + 8 < innerHeight ? wr.bottom + 6 : Math.max(8, wr.top - cr.height - 6)) + "px";
        this.card = card;
    }

    async lookup(word) {
        if (this.jisho.has(word)) return this.jisho.get(word);
        let out = "";
        try {
            const r = await BdApi.Net.fetch("https://jisho.org/api/v1/search/words?keyword=" + encodeURIComponent(word));
            const d = await r.json();
            const hit = d.data?.find((x) => x.japanese?.some((j) => j.word === word || j.reading === word)) || d.data?.[0];
            out = (hit?.senses || []).slice(0, 3).map((s) => s.english_definitions.slice(0, 3).join(", ")).join("; ");
        } catch (e) { console.warn("[KotobaFurigana] jisho", e); }
        this.jisho.set(word, out);
        return out;
    }

    getSettingsPanel() {
        const s = this.settings;
        return BdApi.UI.buildSettingsPanel({
            settings: [
                { type: "radio", id: "modo", name: "Qué mostrar", value: s.modo, options: [
                    { name: "Furigana sobre los kanji", value: "furigana" },
                    { name: "Rōmaji debajo de la línea", value: "romaji" },
                    { name: "Nada (apagado)", value: "apagado" },
                ] },
                { type: "switch", id: "ocultarDominadas", name: "Sin furigana en lo que ya dominas",
                  note: "Palabras «asentado» o «dominado» en Kotoba (lee ~/.local/share/kotoba/conocidas.json).", value: s.ocultarDominadas },
                { type: "switch", id: "soloConKana", name: "Solo mensajes con kana", note: "Los de solo kanji suelen ser chino.", value: s.soloConKana },
                { type: "slider", id: "tam", name: "Tamaño del furigana", value: s.tam, min: 40, max: 80, step: 5, units: "%", markers: [40, 55, 70, 80] },
            ],
            onChange: (_c, id, v) => {
                this.api.Data.save("settings", Object.assign(this.settings, { [id]: v }));
                this.stop(); this.start();
            },
        });
    }
};
