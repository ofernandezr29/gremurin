#!/usr/bin/env python3
"""Build Epiphany's user-stylesheet.css: embeds the hood art (scripts/make-app-art.py) as data URIs."""
import base64, pathlib
R = pathlib.Path(__file__).resolve().parent.parent
T = R / "config/epiphany"
css = (T / "user-stylesheet.src.css").read_text()
for key, name, mime in (("@GIGI_PEEK@", "gigi-peek-small.png", "image/png"),
                        ("@HOOD_HEM@", "hood-hem.svg", "image/svg+xml"),
                        ("@HOOD_PATCH@", "hood-patch.svg", "image/svg+xml")):
    b = base64.b64encode((R / "assets/apps" / name).read_bytes()).decode()
    css = css.replace(key, f"data:{mime};base64," + b)
assert "@GIGI" not in css and "@HOOD" not in css
css = css.replace("SOURCE FILE — scripts/make-epiphany.py turns it into user-stylesheet.css (embeds the hood art).",
                  "GENERATED from user-stylesheet.src.css by scripts/make-epiphany.py — edit that.")
(T / "user-stylesheet.css").write_text(css)
print("wrote", T / "user-stylesheet.css")
