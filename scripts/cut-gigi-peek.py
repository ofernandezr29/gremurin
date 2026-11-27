#!/usr/bin/env python3
"""Cut Gigi out of the «asoma» fan art (wallhaven lymp7l, white background):
writes assets/gigi/gigi-peek.png (head + hands on the ledge) and gigi-head.png.
usage: cut-gigi-peek.py ORIGINAL.jpg"""
import sys, pathlib
from PIL import Image, ImageDraw, ImageFilter
ROOT = pathlib.Path(__file__).resolve().parent.parent
im = Image.open(sys.argv[1]).convert("RGB")
W, H = im.size
LEDGE = 757
work = im.crop((0, 0, W, LEDGE)).copy()
seeds = [(0, 0), (W-1, 0), (0, 700), (W-1, 700), (1000, 10), (200, 400), (1900, 500), (1600, 200),
         (250, 700), (1780, 700), (1000, 200), (700, 200), (1300, 200), (520, 700), (1530, 700), (560, 650), (1500, 650),
         (580, 745), (620, 700), (660, 740), (1450, 700), (1500, 745), (1540, 740), (600, 600), (1520, 600)]
for s in seeds:
    if work.getpixel(s) != (255, 0, 255) and min(work.getpixel(s)) > 225:
        ImageDraw.floodfill(work, s, (255, 0, 255), thresh=40)
px = work.load(); al = Image.new("L", work.size, 255); ap = al.load()
for y in range(work.size[1]):
    for x in range(W):
        if px[x, y] == (255, 0, 255): ap[x, y] = 0
al = al.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.0))
rgba = im.crop((0, 0, W, LEDGE)).copy(); rgba.putalpha(al)
ImageDraw.Draw(rgba).rectangle((1490, 330, 1620, 430), fill=(0, 0, 0, 0))   # speech bubble
out = ROOT / "assets/gigi"; out.mkdir(parents=True, exist_ok=True)
rgba.crop((290, 60, 1750, LEDGE)).save(out / "gigi-peek.png")
head = rgba.crop((560, 60, 1560, LEDGE)); head.thumbnail((512, 512)); head.save(out / "gigi-head.png")   # 512 since 2026-11-27 (256 looked soft)

# round avatar badge for the bar's launcher: her face in a charcoal circle with an orange ring
from PIL import ImageOps
N = 256
face = im.crop((815, 360, 1225, 770)).resize((N, N), Image.LANCZOS).convert("RGBA")
bg = Image.new("RGBA", (N, N), (28, 29, 33, 255)); bg.alpha_composite(face)
m = Image.new("L", (N * 4, N * 4), 0); ImageDraw.Draw(m).ellipse((0, 0, N * 4 - 1, N * 4 - 1), fill=255)
m = m.resize((N, N), Image.LANCZOS)
badge = Image.new("RGBA", (N, N), (0, 0, 0, 0)); badge.paste(bg, (0, 0), m)
ring = Image.new("RGBA", (N * 4, N * 4), (0, 0, 0, 0)); d = ImageDraw.Draw(ring)
d.ellipse((0, 0, N * 4 - 1, N * 4 - 1), outline=(13, 13, 16, 255), width=40)
d.ellipse((40, 40, N * 4 - 41, N * 4 - 41), outline=(251, 154, 44, 255), width=28)
badge.alpha_composite(ring.resize((N, N), Image.LANCZOS))
badge.save(out / "gigi-badge.png")
