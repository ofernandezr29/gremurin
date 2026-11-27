#!/usr/bin/env python3
"""Build the BetterDiscord theme: embeds the hood art (scripts/make-app-art.py) as data URIs."""
import base64, pathlib
R = pathlib.Path(__file__).resolve().parent.parent
T = R / "config/betterdiscord"
css = (T / "Gremurin.src.css").read_text()
for key, name, mime in (("@GIGI_PEEK@", "gigi-peek-small.png", "image/png"),
                        ("@HOOD_HEM@", "hood-hem.svg", "image/svg+xml"),
                        ("@HOOD_PATCH@", "hood-patch.svg", "image/svg+xml")):
    b = base64.b64encode((R / "assets/apps" / name).read_bytes()).decode()
    css = css.replace(key, f"data:{mime};base64," + b)
assert "@" + "GREM" not in css
css = css.replace("SOURCE FILE — scripts/make-betterdiscord.py turns it into Gremurin.theme.css.",
                  "GENERATED from Gremurin.src.css by scripts/make-betterdiscord.py — edit that.")
(T / "Gremurin.theme.css").write_text(css)
print("wrote", T / "Gremurin.theme.css")
