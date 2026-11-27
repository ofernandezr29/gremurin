#!/usr/bin/env python3
"""Art for the rofi launcher (config/rofi/gremurin.rasi), into assets/gigi:
  rofi-peek.png  Gigi peeking over the launcher, hands on its top edge
  rofi-zip.png   the hood's edge: silver zipper + jagged orange teeth
  rofi-sock.png  orange/black sock stripes for the footer
Sizes are at 2x the rasi px sizes (HiDPI)."""
import pathlib
from PIL import Image, ImageDraw
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/gigi"
K = 2
W = 720 * K
ORANGE, ORANGE_D, INK, SILVER, BG2 = (251, 154, 44), (226, 131, 30), (13, 13, 16), (201, 204, 211), (42, 43, 49)

peek = Image.open(OUT / "gigi-peek.png")
ph = 150 * K
pw = round(peek.width * ph / peek.height)
peek = peek.resize((pw, ph), Image.LANCZOS)
c = Image.new("RGBA", (W, ph), (0, 0, 0, 0))
c.alpha_composite(peek, ((W - pw) // 2 + 60 * K, 0))
c.save(OUT / "rofi-peek.png")

# zipper strip (5px) + teeth (14px) on transparent
H = 20 * K
z = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(z)
zt, zb = 0, 6 * K
TW, TD = [34, 24, 40, 28, 30], [1, .7, 1.2, .8, .95]
pts, x, k = [(0, zb)], 0, 0
while x < W:
    tw = TW[k % 5] * K
    pts += [(x + tw * .45, zb + 12 * K * TD[k % 5]), (x + tw, zb)]
    x += tw; k += 1
pts += [(W, zb), (W, zt), (0, zt)]
sh = [(px + 3 * K, py + 3 * K) for px, py in pts]
d.polygon(sh, fill=INK)
d.polygon(pts, fill=ORANGE_D, outline=INK, width=2 * K)
d.rectangle((0, zt, W, zb), fill=BG2)
for i, xx in enumerate(range(2, W, 5 * K)):
    yy = zt + (1 if i % 2 else 3)
    d.rectangle((xx, yy, xx + 3 * K - 1, yy + 2 * K), fill=SILVER)
d.line((0, zb, W, zb), fill=INK, width=2 * K)
z.save(OUT / "rofi-zip.png")

# sock stripes
H = 14 * K
s = Image.new("RGBA", (W, H), INK); d = ImageDraw.Draw(s)
for i in range(-2, W // (22 * K) + 3):
    x0 = i * 44 * K
    d.polygon([(x0, H), (x0 + 22 * K, H), (x0 + 22 * K + 14 * K, 0), (x0 + 14 * K, 0)], fill=ORANGE)
s.save(OUT / "rofi-sock.png")
print("ok")
