#!/usr/bin/env python3
"""Round Gigi pfp badges from her official YouTube channel picture
(assets/gigi/gigi-youtube.jpg, 900x900):
  gigi-pfp.png    512px, whole picture inside the circle (SDDM login)
  gigi-badge.png  256px, tight on her face (bar launcher)
Charcoal ink outline + hood-orange ring, like the bar's pins."""
import pathlib
from PIL import Image, ImageDraw
ROOT = pathlib.Path(__file__).resolve().parent.parent
G = ROOT / "assets/gigi"
src = Image.open(G / "gigi-youtube.jpg").convert("RGBA")

def badge(cx, cy, r, n, out, ring=0.075):
    face = src.crop((cx - r, cy - r, cx + r, cy + r)).resize((n, n), Image.LANCZOS)
    S = n * 4
    m = Image.new("L", (S, S), 0); ImageDraw.Draw(m).ellipse((0, 0, S - 1, S - 1), fill=255)
    b = Image.new("RGBA", (n, n), (0, 0, 0, 0)); b.paste(face, (0, 0), m.resize((n, n), Image.LANCZOS))
    rg = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(rg)
    w_ink, w_or = round(S * ring * 0.5), round(S * ring * 0.42)
    d.ellipse((0, 0, S - 1, S - 1), outline=(13, 13, 16, 255), width=w_ink)
    d.ellipse((w_ink, w_ink, S - 1 - w_ink, S - 1 - w_ink), outline=(251, 154, 44, 255), width=w_or)
    o = w_ink + w_or
    d.ellipse((o, o, S - 1 - o, S - 1 - o), outline=(13, 13, 16, 255), width=max(2, w_ink // 3))
    b.alpha_composite(rg.resize((n, n), Image.LANCZOS))
    b.save(G / out)

badge(445, 425, 415, 512, "gigi-pfp.png", ring=0.06)
badge(375, 370, 215, 256, "gigi-badge.png", ring=0.09)
print("ok")
