#!/usr/bin/env python3
"""Art shared by the Spotify and Discord themes, matching the Hood.qml bar:
hood-hem.svg (silver zipper + irregular jagged orange teeth with hard ink shadow, repeat-x tile),
hood-patch.svg (black X tape + yellow oval + cream fang tag) and gigi-peek-small.png
(Gigi peeking with her hands on the edge, from assets/gigi/gigi-peek.png)."""
import pathlib
from PIL import Image
R = pathlib.Path(__file__).resolve().parent.parent
OUT = R / "assets/apps"; OUT.mkdir(exist_ok=True)
INK, ORANGE, SHADE, BG2, SILVER = "#0d0d10", "#fb9a2c", "#dc8726", "#2a2b31", "#c9ccd3"
YELLOW, CREAM, RED = "#ffcf3f", "#fff4e6", "#c8172f"

# ── hem tile: same tooth widths/depths as Hood.qml (hem 17 = zipper 5 + teeth 12) ──
TW, TD, DEPTH, Z, S = [34, 24, 40, 28, 30], [1, 0.7, 1.2, 0.8, 0.95], 13, 5, 3
W = sum(TW)
pts, x = [(0, Z)], 0
for w, d in zip(TW, TD):
    pts += [(x + w * 0.45, Z + DEPTH * d), (x + w, Z)]
    x += w
poly = lambda dx, dy: " ".join(f"{px + dx:.1f},{py + dy:.1f}" for px, py in pts)
teeth = " ".join(f'<rect x="{i * 5 + 1}" y="{0.6 if i % 2 else 1.6}" width="3" height="2.6" fill="{SILVER}"/>' for i in range(W // 5 + 1))
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{Z + DEPTH * 1.2 + S + 2:.0f}" viewBox="0 0 {W} {Z + DEPTH * 1.2 + S + 2:.0f}">
<polygon points="{poly(S, S)}" fill="{INK}"/>
<polygon points="{poly(0, 0)}" fill="{SHADE}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>
<rect x="-1" y="0" width="{W + 2}" height="{Z}" fill="{BG2}"/>{teeth}
<path d="M0 0H{W}M0 {Z}H{W}" stroke="{INK}" stroke-width="1.4"/>
</svg>'''
(OUT / "hood-hem.svg").write_text(svg)

# ── the patch between the ears ──
tape = "".join(f'''<g transform="translate(40 20) rotate({a})"><rect x="-15.5" y="-2" width="28" height="7" fill="#000" opacity=".35"/>
<rect x="-14" y="-3.5" width="28" height="7" fill="#1a1a1e"/><rect x="-14" y="-3.5" width="28" height="2" fill="#fff" opacity=".12"/></g>''' for a in (41, -41))
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="104" height="44" viewBox="0 0 104 44">
<g transform="translate(14 22) rotate(-10)"><rect x="-8" y="-7" width="20" height="18" fill="{INK}"/>
<rect x="-10" y="-9" width="20" height="18" fill="{CREAM}" stroke="{INK}" stroke-width="1.4"/>
<path d="M-6 -2Q-1 3 4 -2" fill="none" stroke="{INK}" stroke-width="1.4"/>
<path d="M-3 .2L-1.6 3.8L-.2 .9Z" fill="#fff" stroke="{INK}" stroke-width=".9"/><circle cx="5" cy="-4.5" r="1.6" fill="{RED}"/></g>
<ellipse cx="74" cy="27" rx="26" ry="12" fill="{YELLOW}" stroke="{INK}" stroke-width="1.4"/>
<g transform="translate(30 0)">{tape}</g>
</svg>'''
(OUT / "hood-patch.svg").write_text(svg)

# ── Gigi peeking (real art) ──
im = Image.open(R / "assets/gigi/gigi-peek.png").convert("RGBA")   # full cutout: face + hands on the ledge
im = im.crop(im.getbbox())
im = im.resize((300, round(im.height * 300 / im.width)), Image.LANCZOS)
im.save(OUT / "gigi-peek-small.png", optimize=True)
print("wrote", *sorted(p.name for p in OUT.iterdir()))

# ── Gigi ducking: only the ahoge, the hood's ears and the X tape stay above the edge (power off / nap) ──
big = Image.open(R / "assets/gigi/gigi-peek.png").convert("RGBA")
duck = big.crop((0, 0, big.width, 470))
duck.crop(duck.getbbox()).save(OUT / "gigi-duck.png", optimize=True)
