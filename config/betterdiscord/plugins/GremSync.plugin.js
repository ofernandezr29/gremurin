/**
 * @name GremSync
 * @author shadow33
 * @version 1.0.0
 * @description Discord sigue al escritorio gremurin: tema de noche/día según el fondo (grem-wall toggle) y aviso cuando Gigi está en directo (lo que escribe grem-gigi-live).
 * @source ~/Proyectos/gremurin/config/betterdiscord/plugins
 */
"use strict";

const fs = require("fs");
const path = require("path");

const HOME = process.env.HOME;
const STATE = path.join(process.env.XDG_STATE_HOME || path.join(HOME, ".local/state"), "gremurin");
const WALL = path.join(STATE, "wallpaper");
const LIVE = path.join(STATE, "gigi-live.json");

const DEFAULTS = {
    tema: true,          // cambiar de tema con el fondo
    noche: "Gremurin",   // tema con el fondo de noche
    dia: "Gigi",         // tema con el fondo de día
    directo: true,       // chapa + aviso del directo de Gigi
    avisar: true,        // toast/notificación cuando empieza
};

const CSS = `
.gremsync-pill { display:flex; align-items:center; gap:6px; height:22px; margin:0 8px; padding:0 10px 0 8px;
  border-radius:11px; cursor:pointer; font: 700 12px var(--g-font, "Gluten", sans-serif); white-space:nowrap;
  -webkit-app-region:no-drag; app-region:no-drag;
  background: var(--g-bg2, #2a2b31); color: var(--g-cream, #fff4e6); border: 2px solid var(--g-ink, #0d0d10);
  box-shadow: 2px 2px 0 var(--g-ink, #0d0d10); }
.gremsync-pill:hover { transform: translate(-1px,-1px); box-shadow: 3px 3px 0 var(--g-ink, #0d0d10); }
.gremsync-pill .dot { width:9px; height:9px; border-radius:50%; background:#5c1f27; border:1.5px solid var(--g-ink, #0d0d10); }
.gremsync-pill.live { background: var(--g-rose, #ff4f6d); color:#fff; }
.gremsync-pill.live .dot { background:#ff2e3a; box-shadow:0 0 0 3px rgba(255,46,58,.35); animation: gremsync-pulse 1.4s ease-in-out infinite; }
.gremsync-pill.upcoming .dot { background: var(--g-yellow, #ffcf3f); }
@keyframes gremsync-pulse { 50% { box-shadow:0 0 0 6px rgba(255,46,58,0); } }
`;

const readJSON = (p) => { try { return JSON.parse(fs.readFileSync(p, "utf8")); } catch { return null; } };
const mtime = (p) => { try { return fs.statSync(p).mtimeMs; } catch { return 0; } };

module.exports = class GremSync {
    constructor(meta) {
        this.meta = meta;
        this.api = new BdApi(meta.name);
    }

    get settings() {
        return Object.assign({}, DEFAULTS, this.api.Data.load("settings") || {});
    }
    set(key, value) {
        this.api.Data.save("settings", Object.assign(this.settings, { [key]: value }));
        this.seen = {};
        this.tick();
    }

    start() {
        this.seen = {};
        this.live = null;
        this.lastState = null;
        this.api.DOM.addStyle("gremsync", CSS);
        this.timer = setInterval(() => this.tick(), 4000);
        this.tick();
        // the title bar gets re-rendered (window focus, fullscreen…): put the pill back
        this.observer = new MutationObserver(() => this.ensurePill());
        this.observer.observe(document.body, { childList: true, subtree: true });
    }

    stop() {
        clearInterval(this.timer);
        this.observer?.disconnect();
        this.api.DOM.removeStyle("gremsync");
        document.querySelectorAll(".gremsync-pill").forEach((e) => e.remove());
    }

    // ── what the desktop says ─────────────────────────────────────────────
    tick() {
        const s = this.settings;
        const wm = mtime(WALL);
        if (s.tema && wm !== this.seen.wall) {
            this.seen.wall = wm;
            this.applyTheme(this.mode());
        }
        const lm = mtime(LIVE);
        if (lm !== this.seen.live || Date.now() - (this.seen.liveAt || 0) > 60000) {
            this.seen.live = lm;
            this.seen.liveAt = Date.now();
            this.updateLive(s.directo ? readJSON(LIVE) : null);
        }
    }

    mode() {
        let wall = "";
        try { wall = fs.readFileSync(WALL, "utf8").trim(); } catch {}
        if (/night|noche/i.test(path.basename(wall))) return "noche";
        if (/day|dia|día/i.test(path.basename(wall))) return "dia";
        return null;     // some other wallpaper: leave the theme alone
    }

    applyTheme(mode) {
        if (!mode) return;
        const s = this.settings;
        const want = s[mode];
        const other = s[mode === "noche" ? "dia" : "noche"];
        const T = BdApi.Themes;
        if (!want || !T.get(want)) return;
        if (other && other !== want && T.isEnabled(other)) T.disable(other);
        if (!T.isEnabled(want)) T.enable(want);
    }

    // ── Gigi live ─────────────────────────────────────────────────────────
    updateLive(st) {
        const now = Date.now() / 1000;
        let state = null;
        if (st && now - (st.checked || 0) < 15 * 60) {       // grem-gigi-live runs every 3 min from the bar
            if (st.state === "live") state = "live";
            else if (st.state === "upcoming" && st.start > now && st.start - now < 24 * 3600) state = "upcoming";
        }
        const prev = this.lastState;            // null on the first read: no toast for a stream already going
        this.lastState = state || "none";
        this.live = state ? { ...st, state } : null;
        if (state === "live" && prev && prev !== "live" && this.settings.avisar) {
            BdApi.UI.showToast(`Gigi está en directo: ${st.title || ""}`, { type: "info", timeout: 8000 });
            try { new Notification("Gigi está en directo", { body: st.title || "", silent: false }).onclick = () => this.open(); } catch {}
        }
        document.querySelectorAll(".gremsync-pill").forEach((e) => e.remove());
        this.ensurePill();
    }

    ensurePill() {
        if (!this.live) return;
        if (document.querySelector(".gremsync-pill")) return;
        const bar = document.querySelector('[class*="base_"] > [class^="bar_"] [class*="trailing_"]');
        if (!bar) return;
        const L = this.live;
        const el = document.createElement("div");
        el.className = "gremsync-pill " + L.state;
        const dot = document.createElement("span");
        dot.className = "dot";
        const txt = document.createElement("span");
        if (L.state === "live") txt.textContent = "Gigi en directo";
        else {
            const d = new Date(L.start * 1000);
            const today = new Date().toDateString() === d.toDateString();
            txt.textContent = `Gigi ${today ? "hoy" : "mañana"} ${d.toLocaleTimeString("es-ES", { hour: "2-digit", minute: "2-digit" })}`;
        }
        el.title = L.title || "";
        el.append(dot, txt);
        el.addEventListener("click", () => this.open());
        bar.prepend(el);
    }

    open() {
        const url = this.live?.url;
        if (!url || !/^https:\/\/(www\.)?youtube\.com\//.test(url)) return;
        const a = document.createElement("a");
        a.href = url; a.target = "_blank"; a.rel = "noreferrer noopener";
        document.body.appendChild(a); a.click(); a.remove();
    }

    // ── settings ──────────────────────────────────────────────────────────
    getSettingsPanel() {
        const s = this.settings;
        const themes = BdApi.Themes.getAll().map((t) => ({ label: t.name, value: t.name }));
        return BdApi.UI.buildSettingsPanel({
            settings: [
                { type: "category", id: "t", name: "Tema", collapsible: false, shown: true, settings: [
                    { type: "switch", id: "tema", name: "Seguir el fondo de gremurin",
                      note: "Con grem-wall toggle (fondo de noche/día) se cambia el tema de Discord.", value: s.tema },
                    { type: "dropdown", id: "noche", name: "Tema de noche", value: s.noche, options: themes },
                    { type: "dropdown", id: "dia", name: "Tema de día", value: s.dia, options: themes },
                ] },
                { type: "category", id: "g", name: "Directo de Gigi", collapsible: false, shown: true, settings: [
                    { type: "switch", id: "directo", name: "Chapa en la barra de título",
                      note: "Lee ~/.local/state/gremurin/gigi-live.json (lo escribe la barra cada 3 min).", value: s.directo },
                    { type: "switch", id: "avisar", name: "Avisar cuando empiece", value: s.avisar },
                ] },
            ],
            onChange: (_cat, id, value) => this.set(id, value),
        });
    }
};
