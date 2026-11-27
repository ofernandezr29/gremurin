#!/usr/bin/env python3
"""Lock / login backgrounds from a real Gigi wallpaper: blurred + darkened,
the hood band + orange hem on the edges and Gigi peeking over the password field
(hyprlock draws the clock and the field on top).
usage: make-lock-gigi.py [wallpapers/gigi-punos.jpg]"""
import sys, pathlib, subprocess
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw
ROOT = pathlib.Path(__file__).resolve().parent.parent
src = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "wallpapers/gigi-punos.jpg"
W, H, SC = 1920, 1200, 1.5               # eDP-1, scale 1.5 (hyprlock positions are logical px)
bg = Image.open(src).convert("RGB").resize((W, H), Image.LANCZOS)
bg = bg.filter(ImageFilter.GaussianBlur(22))
bg = ImageEnhance.Brightness(bg).enhance(0.42).convert("RGBA")
tint = Image.new("RGBA", (W, H), (18, 19, 21, 90)); bg.alpha_composite(tint)
# the hood's band across the top and the jacket's orange hem along the bottom (boot/build.py helpers,
# same as GRUB / Plymouth); was sock stripes before 2026-11-27
import importlib.util, shutil
spec = importlib.util.spec_from_file_location("bootb", ROOT / "boot/build.py")
B = importlib.util.module_from_spec(spec); spec.loader.exec_module(B)
B.render(B.svg(W, H, B.hood_band(W, 44, 1.6) + f'<rect x="0" y="{H-44}" width="{W}" height="44" fill="{B.P["orange"]}"/>'
               + B.hood_edge(W, H - 44, 1.6, flip=True)), B.TMP / "edges.png")
bg.alpha_composite(Image.open(B.TMP / "edges.png").convert("RGBA"))
shutil.rmtree(B.TMP, ignore_errors=True)
out = ROOT / "wallpapers/lock"; out.mkdir(exist_ok=True)
bg.convert("RGB").save(out / "gremurin-login.png")
# Gigi peeking over the password field (field: 58 px tall, centre at +90 logical below the middle)
peek = Image.open(ROOT / "assets/gigi/gigi-peek.png")
pw = 560; ph = round(peek.height * pw / peek.width)
peek = peek.resize((pw, ph), Image.LANCZOS)
field_top = 641                      # top of the orange edge around the field (362x80 logical at 0,-90; was 656 for the bare field)
bg.alpha_composite(peek, ((W - pw) // 2, round(field_top - ph + 4)))
bg.convert("RGB").save(out / "gremurin-lock.png")
print(out / "gremurin-lock.png")
