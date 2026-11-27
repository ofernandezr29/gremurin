/**
 * @name PupitreEstado
 * @author shadow33
 * @version 1.0.0
 * @description Tu estado de Discord sigue a Pupitre: «Estudiando X · hasta 17:25» (y No molestar) mientras corre el pomodoro, «En clase» según tu horario. Al acabar vuelve tu estado de antes.
 * @source ~/Proyectos/gremurin/config/betterdiscord/plugins
 */
"use strict";

const fs = require("fs");
const path = require("path");

const ESTADO = path.join(process.env.XDG_STATE_HOME || path.join(process.env.HOME, ".local/state"), "pupitre", "estado.json");

const DEFAULTS = {
    estudio: true,
    estudioEmoji: "📚",
    estudioTexto: "Estudiando {asignatura} · hasta {hora}",
    estudioDnd: true,
    descanso: false,
    descansoEmoji: "☕",
    descansoTexto: "Descanso de pomodoro · {min} min",
    clase: true,
    claseEmoji: "🎓",
    claseTexto: "En clase: {asignatura}",
    claseDnd: false,
};

const fmtTime = (ms) => new Date(ms).toLocaleTimeString("es-ES", { hour: "2-digit", minute: "2-digit" });

module.exports = class PupitreEstado {
    constructor(meta) {
        this.meta = meta;
        this.api = new BdApi(meta.name);
    }

    get settings() { return Object.assign({}, DEFAULTS, this.api.Data.load("settings") || {}); }

    start() {
        const W = BdApi.Webpack;
        this.Proto = W.getModule((m) => m?.ProtoClass?.typeName?.endsWith(".PreloadedUserSettings"), { searchExports: true });
        this.Store = W.getStore("UserSettingsProtoStore");
        if (!this.Proto || !this.Store) {
            BdApi.UI.showToast("PupitreEstado: Discord ha cambiado sus ajustes internos, no puedo poner el estado.", { type: "error" });
            return;
        }
        this.timer = setInterval(() => this.tick(), 10000);
        this.tick();
    }

    stop() {
        clearInterval(this.timer);
        this.restore();
    }

    // ── what Pupitre says ─────────────────────────────────────────────────
    read() {
        try { return JSON.parse(fs.readFileSync(ESTADO, "utf8")); } catch { return null; }
    }

    /** The status we want right now, or null for "leave it as the user had it". */
    wanted(e, now = Date.now()) {
        const s = this.settings;
        if (!e || !e.abierta || now / 1000 - (e.actualizado || 0) > 180) return null;   // closed or hung
        const p = e.pomodoro || {};
        const vars = (extra) => Object.assign({ asignatura: p.asignatura || "", min: Math.round((p.restante || 0) / 60) }, extra);
        if (p.corriendo && p.fin * 1000 > now) {
            if (p.fase === "trabajo" && s.estudio)
                return this.make(s.estudioEmoji, s.estudioTexto, vars({ hora: fmtTime(p.fin * 1000) }), s.estudioDnd, p.fin * 1000 + 60000);
            if (p.fase !== "trabajo" && s.descanso)
                return this.make(s.descansoEmoji, s.descansoTexto, vars({ min: Math.max(1, Math.round((p.fin * 1000 - now) / 60000)), hora: fmtTime(p.fin * 1000) }), false, p.fin * 1000 + 60000);
        }
        if (s.clase) {
            const d = new Date(now);
            const dia = (d.getDay() + 6) % 7, min = d.getHours() * 60 + d.getMinutes();
            const c = (e.clases || []).find((c) => c.dia === dia && c.inicio <= min && min < c.fin);
            if (c) {
                const end = new Date(d); end.setHours(0, c.fin, 0, 0);
                return this.make(s.claseEmoji, s.claseTexto, { asignatura: c.asignatura, aula: c.aula || "", hora: fmtTime(+end) }, s.claseDnd, +end);
            }
        }
        return null;
    }

    make(emoji, tpl, vars, dnd, expires) {
        let text = tpl.replace(/\{(\w+)\}/g, (_, k) => vars[k] ?? "");
        text = text.replace(/\s+·\s*$/, "").replace(/:\s*$/, "").replace(/\s{2,}/g, " ").trim().slice(0, 128);
        return { text, emoji: emoji || "", dnd: !!dnd, expires: Math.round(expires) };
    }

    tick() {
        const want = this.wanted(this.read());
        const mine = this.api.Data.load("aplicado");    // what we put (survives a Discord restart)
        if (mine && !this.stillOurs(mine)) {           // the user changed it by hand: hands off
            this.api.Data.save("aplicado", null);
            this.api.Data.save("antes", null);
            return;
        }
        if (want) {
            if (mine && mine.text === want.text && mine.emoji === want.emoji && mine.dnd === want.dnd) return;
            if (!mine) this.api.Data.save("antes", this.current());
            this.apply(want);
            this.api.Data.save("aplicado", want);
        } else if (mine) {
            this.restore();
        }
    }

    // ── Discord settings ──────────────────────────────────────────────────
    current() {
        const st = this.Store?.settings?.status;
        const cs = st?.customStatus;
        return {
            custom: cs ? { text: cs.text || "", emojiId: String(cs.emojiId || "0"), emojiName: cs.emojiName || "", expiresAtMs: String(cs.expiresAtMs || "0"), createdAtMs: String(cs.createdAtMs || "0") } : null,
            status: st?.status?.value || "online",
        };
    }

    stillOurs(mine) {
        const cur = this.current();
        if (!cur.custom) return Number(mine.expires) < Date.now() + 5000;    // expired on its own: still "ours" to restore
        return cur.custom.text === mine.text;
    }

    apply(w) {
        this.Proto.updateAsync("status", (s) => {
            s.customStatus = { text: w.text, emojiId: "0", emojiName: w.emoji, expiresAtMs: String(w.expires), createdAtMs: String(Date.now()) };
            if (w.dnd) s.status = { value: "dnd" };
        }, 0);
    }

    restore() {
        const mine = this.api.Data.load("aplicado");
        if (!mine || !this.Proto) return;
        const antes = this.api.Data.load("antes") || { custom: null, status: "online" };
        if (this.stillOurs(mine)) {
            this.Proto.updateAsync("status", (s) => {
                const c = antes.custom;
                const expired = c && c.expiresAtMs !== "0" && Number(c.expiresAtMs) < Date.now();
                s.customStatus = c && !expired ? { ...c } : undefined;
                if (mine.dnd) s.status = { value: antes.status || "online" };
            }, 0);
        }
        this.api.Data.save("aplicado", null);
        this.api.Data.save("antes", null);
    }

    // ── settings ──────────────────────────────────────────────────────────
    getSettingsPanel() {
        const s = this.settings;
        const t = (id, name, note) => ({ type: "text", id, name, note, value: s[id] });
        const sw = (id, name, note) => ({ type: "switch", id, name, note, value: s[id] });
        return BdApi.UI.buildSettingsPanel({
            settings: [
                { type: "category", id: "e", name: "Pomodoro", collapsible: false, shown: true, settings: [
                    sw("estudio", "Estado mientras estudias", "Cuando el pomodoro de Pupitre está corriendo en fase de trabajo."),
                    t("estudioEmoji", "Emoji"), t("estudioTexto", "Texto", "Huecos: {asignatura}, {hora} (fin), {min}."),
                    sw("estudioDnd", "Poner «No molestar»", "Y volver al estado de antes al parar."),
                    sw("descanso", "Estado en los descansos"), t("descansoEmoji", "Emoji"), t("descansoTexto", "Texto"),
                ] },
                { type: "category", id: "c", name: "Clases (horario de Pupitre)", collapsible: false, shown: true, settings: [
                    sw("clase", "Estado durante tus clases"), t("claseEmoji", "Emoji"),
                    t("claseTexto", "Texto", "Huecos: {asignatura}, {aula}, {hora} (fin)."), sw("claseDnd", "Poner «No molestar»"),
                ] },
            ],
            onChange: (_c, id, value) => {
                this.api.Data.save("settings", Object.assign(this.settings, { [id]: value }));
                this.tick();
            },
        });
    }
};
