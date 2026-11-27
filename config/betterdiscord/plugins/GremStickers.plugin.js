/**
 * @name GremStickers
 * @author shadow33
 * @version 1.0.0
 * @description Tus propios stickers sin Nitro: un botón del grem en la barra del chat con las imágenes de ~/Imágenes/Stickers (cada carpeta es un paquete). Al pulsar uno se adjunta al mensaje; Mayús+clic lo envía al momento.
 * @source ~/Proyectos/gremurin/config/betterdiscord/plugins
 */
"use strict";

const fs = require("fs");
const path = require("path");

const HOME = process.env.HOME;
const IMG = /\.(png|gif|webp|jpe?g|apng)$/i;
const MIME = { png: "image/png", apng: "image/apng", gif: "image/gif", webp: "image/webp", jpg: "image/jpeg", jpeg: "image/jpeg" };

function picturesDir() {
    for (const dir of [process.env.XDG_CONFIG_HOME, path.join(HOME, ".config")]) {
        try {
            const conf = fs.readFileSync(path.join(dir, "user-dirs.dirs"), "utf8");
            const m = conf.match(/^XDG_PICTURES_DIR="(.+)"$/m);
            if (m) return m[1].replace("$HOME", HOME);
        } catch {}
    }
    return path.join(HOME, "Pictures");
}

const DEFAULTS = { carpeta: path.join(picturesDir(), "Stickers"), tam: 88, recientes: [] };

const GREM_ICON = `<svg viewBox="-16 8 232 158" width="22" height="22" aria-hidden="true"><path d="M100 18 C152 18 184 56 188 100 C191 132 178 150 150 152 L50 152 C22 150 9 132 12 100 C16 56 48 18 100 18 Z" fill="currentColor" opacity=".28"/><path d="M100 18 C152 18 184 56 188 100 C191 132 178 150 150 152 L50 152 C22 150 9 132 12 100 C16 56 48 18 100 18 Z" fill="none" stroke="currentColor" stroke-width="13" stroke-linejoin="round"/><circle cx="64" cy="66" r="11" fill="currentColor"/><path d="M122 52 L148 78 M148 52 L122 78" stroke="currentColor" stroke-width="12" stroke-linecap="round"/><path d="M80 96 C80 112 97 115 102 104 C107 115 124 112 124 96" fill="none" stroke="currentColor" stroke-width="10" stroke-linecap="round"/></svg>`;

const CSS = `
.gremstk-pop { position:fixed; z-index:1002; width:392px; max-height:430px; display:flex; flex-direction:column;
  background: var(--g-bg1, var(--background-base-low, #2b2d31)); color: var(--g-cream, var(--text-default, #dbdee1));
  border: 2px solid var(--g-orange, #fb9a2c); border-radius: 12px; box-shadow: 4px 4px 0 var(--g-ink, #000); overflow:hidden;
  font-family: var(--g-read, inherit); }
.gremstk-head { display:flex; gap:6px; padding:8px; align-items:center; border-bottom: 2px dashed var(--g-hair, #444); }
.gremstk-head input { flex:1; min-width:0; height:28px; border-radius:8px; padding:0 10px; outline:none;
  border: 2px solid var(--g-ink, #111); background: var(--g-bg0, #1e1f22); color: inherit; font: inherit; }
.gremstk-head button { height:28px; border-radius:8px; border:2px solid var(--g-ink,#111); cursor:pointer; padding:0 8px;
  background: var(--g-bg3, #3a3c42); color: inherit; font: 700 12px var(--g-font, inherit); }
.gremstk-tabs { display:flex; gap:4px; padding:6px 8px 0; flex-wrap:wrap; }
.gremstk-tab { padding:3px 10px; border-radius:10px; cursor:pointer; font: 700 12px var(--g-font, inherit);
  border:2px solid var(--g-ink, #111); background: var(--g-bg2, #313338); }
.gremstk-tab.on { background: var(--g-yellow, #ffcf3f); color: var(--g-ink, #111); box-shadow: 2px 2px 0 var(--g-orange, #fb9a2c); }
.gremstk-grid { display:grid; gap:6px; padding:8px; overflow-y:auto; }
.gremstk-cell { aspect-ratio:1; border-radius:10px; cursor:pointer; display:flex; align-items:center; justify-content:center;
  background: var(--g-bg0, #1e1f22); border:2px solid transparent; }
.gremstk-cell:hover { border-color: var(--g-orange, #fb9a2c); transform: translate(-1px,-1px); box-shadow: 2px 2px 0 var(--g-ink,#000); }
.gremstk-cell img { max-width:92%; max-height:92%; object-fit:contain; pointer-events:none; }
.gremstk-empty { grid-column:1/-1; padding:24px 16px; text-align:center; opacity:.8; font-size:13px; line-height:1.5; }
.gremstk-foot { padding:4px 10px 8px; font-size:11px; opacity:.6; }
`;

module.exports = class GremStickers {
    constructor(meta) {
        this.meta = meta;
        this.api = new BdApi(meta.name);
        this.urls = new Map();     // file → blob: URL (thumbnails)
    }

    get settings() { return Object.assign({}, DEFAULTS, this.api.Data.load("settings") || {}); }
    save(k, v) { this.api.Data.save("settings", Object.assign(this.settings, { [k]: v })); }

    start() {
        const W = BdApi.Webpack;
        this.Upload = W.getByKeys("addFiles", "addFile");
        this.Channels = W.getStore("SelectedChannelStore");
        this.api.DOM.addStyle("gremstk", CSS);
        this.observer = new MutationObserver(() => this.inject());
        this.observer.observe(document.body, { childList: true, subtree: true });
        this.inject();
        this.onKey = (e) => { if (e.key === "Escape" && this.pop) { this.close(); e.stopPropagation(); } };
        this.onDown = (e) => { if (this.pop && !this.pop.contains(e.target) && !e.target.closest?.(".gremstk-btn")) this.close(); };
        document.addEventListener("keydown", this.onKey, true);
        document.addEventListener("mousedown", this.onDown, true);
    }

    stop() {
        this.observer?.disconnect();
        document.removeEventListener("keydown", this.onKey, true);
        document.removeEventListener("mousedown", this.onDown, true);
        this.close();
        document.querySelectorAll(".gremstk-btn").forEach((e) => e.remove());
        this.api.DOM.removeStyle("gremstk");
        for (const u of this.urls.values()) URL.revokeObjectURL(u);
        this.urls.clear();
    }

    // ── the chat bar button ───────────────────────────────────────────────
    inject() {
        for (const bar of document.querySelectorAll('[class*="channelTextArea"] [class*="buttons_"]')) {
            if (bar.querySelector(":scope > .gremstk-btn")) continue;
            const ref = bar.querySelector(":scope > .expression-picker-chat-input-button");
            const inner = ref?.querySelector('[role="button"]');
            const wrap = document.createElement("div");
            wrap.className = "gremstk-btn " + (ref ? ref.className.replace("expression-picker-chat-input-button", "").trim() : "");
            const btn = document.createElement("div");
            btn.className = inner ? inner.className : "";
            btn.setAttribute("role", "button");
            btn.setAttribute("tabindex", "0");
            btn.setAttribute("aria-label", "Stickers grem");
            btn.title = "Stickers grem";
            const w2 = document.createElement("div");
            w2.className = inner?.firstElementChild?.className || "";
            w2.style.cssText = "display:flex;align-items:center;justify-content:center";
            w2.innerHTML = GREM_ICON;
            btn.appendChild(w2);
            wrap.appendChild(btn);
            btn.addEventListener("click", (e) => { e.preventDefault(); this.pop ? this.close() : this.open(wrap); });
            if (ref) bar.insertBefore(wrap, ref); else bar.prepend(wrap);
        }
    }

    // ── stickers on disk ──────────────────────────────────────────────────
    packs() {
        const root = this.settings.carpeta;
        const out = [];
        let entries = [];
        try {      // BD's fs wrapper has no withFileTypes
            entries = fs.readdirSync(root).map((name) => {
                let dir = false;
                try { dir = fs.statSync(path.join(root, name)).isDirectory(); } catch {}
                return { name, dir };
            });
        } catch { return out; }
        const loose = entries.filter((e) => !e.dir && IMG.test(e.name)).map((e) => path.join(root, e.name));
        for (const d of entries.filter((e) => e.dir).sort((a, b) => a.name.localeCompare(b.name))) {
            let files = [];
            try { files = fs.readdirSync(path.join(root, d.name)).filter((f) => IMG.test(f)).sort().map((f) => path.join(root, d.name, f)); } catch {}
            if (files.length) out.push({ name: d.name, files });
        }
        if (loose.length) out.push({ name: "Sueltos", files: loose.sort() });
        return out;
    }

    url(file) {
        if (!this.urls.has(file)) {
            try {
                const ext = path.extname(file).slice(1).toLowerCase();
                this.urls.set(file, URL.createObjectURL(new Blob([fs.readFileSync(file, null)], { type: MIME[ext] || "image/png" })));
            } catch { return ""; }
        }
        return this.urls.get(file);
    }

    // ── the picker ────────────────────────────────────────────────────────
    open(anchor) {
        this.close();
        const s = this.settings;
        const packs = this.packs();
        const recent = (s.recientes || []).filter((f) => fs.existsSync(f));
        if (recent.length) packs.unshift({ name: "Recientes", files: recent });
        const pop = document.createElement("div");
        pop.className = "gremstk-pop";
        const head = document.createElement("div");
        head.className = "gremstk-head";
        const q = document.createElement("input");
        q.placeholder = "Buscar sticker…";
        const folder = document.createElement("button");
        folder.textContent = "Carpeta";
        folder.title = s.carpeta;
        folder.onclick = () => { try { fs.mkdirSync(s.carpeta, { recursive: true }); } catch {} this.openFolder(s.carpeta); };
        head.append(q, folder);
        const tabs = document.createElement("div");
        tabs.className = "gremstk-tabs";
        const grid = document.createElement("div");
        grid.className = "gremstk-grid";
        grid.style.gridTemplateColumns = `repeat(auto-fill, minmax(${s.tam}px, 1fr))`;
        const foot = document.createElement("div");
        foot.className = "gremstk-foot";
        foot.textContent = "Clic: adjuntar · Mayús+clic: enviar ya";
        pop.append(head, tabs, grid, foot);

        let cur = packs.find((p) => p.name === this.api.Data.load("pack")) || packs[0];
        const draw = () => {
            tabs.replaceChildren(...packs.map((p) => {
                const t = document.createElement("div");
                t.className = "gremstk-tab" + (p === cur ? " on" : "");
                t.textContent = p.name;
                t.onclick = () => { cur = p; q.value = ""; this.api.Data.save("pack", p.name); draw(); };
                return t;
            }));
            const term = q.value.trim().toLowerCase();
            const files = term ? [...new Set(packs.flatMap((p) => p.files))].filter((f) => path.basename(f).toLowerCase().includes(term)) : (cur?.files || []);
            if (!files.length) {
                const e = document.createElement("div");
                e.className = "gremstk-empty";
                e.textContent = packs.length ? "Nada con ese nombre." : `No hay stickers todavía. Mete imágenes (png, gif, webp) en ${s.carpeta} — cada subcarpeta es un paquete.`;
                grid.replaceChildren(e);
                return;
            }
            grid.replaceChildren(...files.map((f) => {
                const c = document.createElement("div");
                c.className = "gremstk-cell";
                c.title = path.basename(f).replace(IMG, "");
                const img = document.createElement("img");
                img.loading = "lazy";
                img.src = this.url(f);
                c.appendChild(img);
                c.onclick = (e) => this.pick(f, e.shiftKey);
                return c;
            }));
        };
        q.oninput = draw;
        draw();
        document.body.appendChild(pop);
        const r = anchor.getBoundingClientRect();
        const pr = pop.getBoundingClientRect();
        pop.style.left = Math.max(8, Math.min(window.innerWidth - pr.width - 8, r.right - pr.width)) + "px";
        pop.style.top = Math.max(8, r.top - pr.height - 10) + "px";
        this.pop = pop;
        setTimeout(() => q.focus(), 0);
    }

    close() {
        this.pop?.remove();
        this.pop = null;
    }

    openFolder(dir) {
        try { DiscordNative.fileManager.showItemInFolder(dir); } catch {}
    }

    pick(file, send) {
        const ch = this.Channels?.getChannelId();
        if (!ch || !this.Upload) return BdApi.UI.showToast("Abre un canal primero", { type: "error" });
        let buf;
        try { buf = fs.readFileSync(file, null); } catch (e) { return BdApi.UI.showToast("No puedo leer " + path.basename(file), { type: "error" }); }
        const ext = path.extname(file).slice(1).toLowerCase();
        const f = new File([buf], path.basename(file), { type: MIME[ext] || "image/png" });
        this.Upload.addFiles({ files: [{ file: f, platform: 1 }], channelId: ch, showLargeMessageDialog: false, draftType: 0 });
        const rec = [file, ...(this.settings.recientes || []).filter((x) => x !== file)].slice(0, 16);
        this.save("recientes", rec);
        this.close();
        if (send) setTimeout(() => this.pressEnter(), 120);
    }

    pressEnter() {
        const box = document.querySelector('[class*="channelTextArea"] [role="textbox"]');
        if (!box) return;
        box.focus();
        box.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", code: "Enter", keyCode: 13, which: 13, bubbles: true, cancelable: true }));
    }

    getSettingsPanel() {
        const s = this.settings;
        return BdApi.UI.buildSettingsPanel({
            settings: [
                { type: "text", id: "carpeta", name: "Carpeta de stickers", note: "Cada subcarpeta es un paquete (pestaña).", value: s.carpeta },
                { type: "slider", id: "tam", name: "Tamaño de las miniaturas", value: s.tam, min: 56, max: 140, step: 4, units: "px", markers: [56, 88, 120, 140] },
            ],
            onChange: (_c, id, v) => this.save(id, v),
        });
    }
};
