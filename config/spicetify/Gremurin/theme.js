// gremurin: Gigi peeks over the player pocket while music plays, ducks when paused.
(function grem() {
    const P = window.Spicetify && Spicetify.Player;
    if (!P || !P.addEventListener || !document.body) { setTimeout(grem, 300); return; }
    const sync = () => {
        let playing = false;
        try { playing = P.isPlaying(); } catch (e) {}
        document.body.classList.toggle("grem-playing", !!playing);
        document.body.classList.toggle("grem-paused", !playing);
    };
    P.addEventListener("onplaypause", sync);
    P.addEventListener("songchange", sync);
    sync();
})();
