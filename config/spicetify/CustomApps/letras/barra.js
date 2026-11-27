// letras · barra: sends the line that's playing to the gremurin bar.
// The bar runs grem-letras-puente (127.0.0.1:47389) and shows the line in its
// music pocket. Japanese goes as romaji. Nothing is sent if the bridge isn't up
// (other desktops, bar restarting): it just retries every 30 s.
(function letrasBarra() {
    if (!window.Spicetify?.Player?.addEventListener || !Spicetify.Player.data) { setTimeout(letrasBarra, 500); return; }
    const URL_ = "http://127.0.0.1:47389/linea";
    let track = null, res = null, lastKey = "", lastSent = 0, downUntil = 0;

    async function send(text, playing) {
        if (Date.now() < downUntil) return;
        try {
            await fetch(URL_, {
                method: "POST", headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ text, playing, uri: track?.uri || "" }),
            });
            lastSent = Date.now();
        } catch {
            downUntil = Date.now() + 30000;   // no bar listening; try again later
        }
    }

    async function load() {
        track = LetrasMotor.track();
        res = null;
        if (!track || !LetrasLS.get("barra", true)) return;
        const t = track;
        try {
            await LetrasMotor.get(t, { onLines: (r) => { if (track === t) res = r; } });
            // romaji may arrive later than the lines; res is the same object, now filled
        } catch {}
    }

    function tick() {
        const on = LetrasLS.get("barra", true);
        const playing = !!Spicetify.Player.isPlaying?.();
        let text = "";
        if (on && res?.synced && track) {
            const i = LetrasMotor.lineAt(res, Spicetify.Player.getProgress() + LetrasMotor.offset(track) + 150);
            if (i >= 0) text = (res.romaji && res.romaji[i]) || res.lines[i].text || "";
        }
        const key = text + "|" + playing;
        // on change, plus a heartbeat every 2 s so the bar can drop a stale line
        if (key !== lastKey || (playing && text && Date.now() - lastSent > 2000)) {
            lastKey = key;
            send(text, playing);
        }
    }

    Spicetify.Player.addEventListener("songchange", load);
    window.addEventListener("letras:barra", load);       // toggled from the page
    load();
    setInterval(tick, 200);
})();
