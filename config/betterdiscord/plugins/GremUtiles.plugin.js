/**
 * @name GremUtiles
 * @author shadow33
 * @version 1.0.0
 * @description Menú «Grem» en el clic derecho de los mensajes: copiar en Markdown, copiar como cita (con autor y enlace), copiar la hora exacta y guardar todos los adjuntos en Descargas.
 * @source ~/Proyectos/gremurin/config/betterdiscord/plugins
 */
"use strict";

const fs = require("fs");
const path = require("path");

const HOME = process.env.HOME;

function downloadsDir() {
    for (const dir of [process.env.XDG_CONFIG_HOME, path.join(HOME, ".config")]) {
        try {
            const m = fs.readFileSync(path.join(dir, "user-dirs.dirs"), "utf8").match(/^XDG_DOWNLOAD_DIR="(.+)"$/m);
            if (m) return m[1].replace("$HOME", HOME);
        } catch {}
    }
    return path.join(HOME, "Downloads");
}

function copy(text, what) {
    try {
        if (window.DiscordNative?.clipboard?.copy) DiscordNative.clipboard.copy(text);
        else navigator.clipboard.writeText(text);
        BdApi.UI.showToast(`${what} copiado`, { type: "success" });
    } catch (e) {
        BdApi.UI.showToast("No he podido copiar: " + e.message, { type: "error" });
    }
}

const safeName = (s) => s.replace(/[\/\0]/g, "_").replace(/^\.+/, "_").slice(0, 180) || "adjunto";

module.exports = class GremUtiles {
    constructor(meta) {
        this.meta = meta;
        this.api = new BdApi(meta.name);
    }

    start() {
        this.Channels = BdApi.Webpack.getStore("ChannelStore");
        this.unpatch = BdApi.ContextMenu.patch("message", (tree, props) => {
            const msg = props?.message;
            if (!msg) return;
            const items = [
                { label: "Copiar en Markdown", id: "grem-md", disabled: !msg.content, action: () => copy(msg.content, "Markdown") },
                { label: "Copiar como cita", id: "grem-quote", action: () => copy(this.quote(msg, props.channel), "Cita") },
                { label: "Copiar fecha y hora", id: "grem-time", action: () => copy(this.when(msg), "Fecha") },
            ];
            const files = this.attachments(msg);
            if (files.length)
                items.push({ label: `Guardar ${files.length === 1 ? "adjunto" : files.length + " adjuntos"} en Descargas`, id: "grem-save", action: () => this.save(files, msg) });
            const menu = BdApi.ContextMenu.buildItem({ type: "submenu", label: "Grem", id: "grem-utiles", items });
            // the tree is either the menu itself or a wrapper around it
            let kids = tree?.props?.children;
            if (!Array.isArray(kids)) kids = kids?.props?.children;
            if (Array.isArray(kids)) kids.splice(Math.max(0, kids.length - 1), 0, BdApi.ContextMenu.buildItem({ type: "separator" }), menu);
        });
    }

    stop() {
        this.unpatch?.();
    }

    link(msg, channel) {
        const ch = channel || this.Channels?.getChannel(msg.channel_id);
        return `https://discord.com/channels/${ch?.guild_id || "@me"}/${msg.channel_id}/${msg.id}`;
    }

    quote(msg, channel) {
        const body = (msg.content || "").split("\n").map((l) => "> " + l).join("\n");
        const who = msg.author?.globalName || msg.author?.global_name || msg.author?.username || "alguien";
        const extra = this.attachments(msg).map((a) => "> " + a.url).join("\n");
        return [body, extra].filter((s) => s.replace(/>\s*/g, "")).join("\n") + `\n— **${who}** · ${this.link(msg, channel)}`;
    }

    when(msg) {
        const d = new Date(msg.timestamp?.toDate?.() ?? msg.timestamp);
        return d.toLocaleString("es-ES", { dateStyle: "full", timeStyle: "medium" });
    }

    attachments(msg) {
        const out = (msg.attachments || []).map((a) => ({ url: a.url, name: a.filename }));
        for (const e of msg.embeds || []) {
            const u = e.image?.url || e.video?.url || e.thumbnail?.url;
            if (u && !out.some((o) => o.url === u)) out.push({ url: u, name: path.basename(new URL(u).pathname) });
        }
        return out.filter((a) => /^https:\/\//.test(a.url));
    }

    async save(files, msg) {
        const dir = downloadsDir();
        let ok = 0;
        for (const f of files) {
            try {
                const res = await BdApi.Net.fetch(f.url);
                if (!res.ok) throw new Error("HTTP " + res.status);
                const buf = new Uint8Array(await res.arrayBuffer());
                let name = safeName(f.name || "adjunto"), dest = path.join(dir, name), n = 1;
                while (fs.existsSync(dest)) {
                    const ext = path.extname(name);
                    dest = path.join(dir, `${path.basename(name, ext)} (${n++})${ext}`);
                }
                fs.writeFileSync(dest, buf);
                ok++;
            } catch (e) {
                console.warn("[GremUtiles]", f.url, e);
            }
        }
        BdApi.UI.showToast(ok === files.length ? `Guardado en ${dir}` : `Guardados ${ok} de ${files.length} en ${dir}`, { type: ok ? "success" : "error" });
    }
};
