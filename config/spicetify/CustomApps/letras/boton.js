// letras: mic button in the player bar (next to Spotify's lyrics button) that
// opens / closes the lyrics page. Spicetify.Playbar.Button doesn't render on
// Spotify 1.3.x, so the button is put in by hand and re-added if React redraws.
(function letrasBoton() {
    if (!window.Spicetify?.Platform?.History) { setTimeout(letrasBoton, 300); return; }
    const H = Spicetify.Platform.History;
    const here = () => H.location.pathname === "/letras";
    const ICON = `<svg role="img" height="16" width="16" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v4"/></svg>`;

    const style = document.createElement("style");
    style.textContent = `
        #letras-btn { position: relative; }
        #letras-btn[data-active="true"] { color: var(--spice-button, #fb9a2c) !important; }
        #letras-btn[data-active="true"]::after {
            content: ""; position: absolute; bottom: 0; left: 50%; width: 4px; height: 4px;
            border-radius: 50%; background: currentColor; transform: translateX(-50%);
        }`;
    document.head.appendChild(style);

    function paint(b) {
        b.dataset.active = String(here());
        b.setAttribute("aria-pressed", String(here()));
    }
    function ensure() {
        const bar = document.querySelector('[data-testid="now-playing-bar"]');
        if (!bar) return;
        const old = document.getElementById("letras-btn");
        if (old && bar.contains(old)) return;
        const ref = bar.querySelector('[data-testid="lyrics-button"]') || bar.querySelector('[data-testid="control-button-queue"]');
        if (!ref) return;
        const b = document.createElement("button");
        b.id = "letras-btn";
        b.className = ref.className;
        b.setAttribute("aria-label", "Letras");
        b.title = "Letras";
        b.innerHTML = `<span aria-hidden="true" class="${ref.querySelector("span")?.className || ""}">${ICON}</span>`;
        b.addEventListener("click", () => (here() ? H.goBack() : H.push("/letras")));
        paint(b);
        ref.parentElement.insertBefore(b, ref);
    }
    let queued = false;
    new MutationObserver(() => {
        if (queued) return;
        queued = true;
        requestAnimationFrame(() => { queued = false; ensure(); });
    }).observe(document.body, { childList: true, subtree: true });
    H.listen(() => { const b = document.getElementById("letras-btn"); if (b) paint(b); });
    ensure();
})();
