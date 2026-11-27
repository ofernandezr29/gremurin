#!/usr/bin/env python3
"""Gremurin wallpaper generator — original vector art, no fan/official art used.

Motifs: Gigi's orange hoodie, the black/orange striped sock, yellow + orange
band-aids, the Grem (her fan mascot) and her
red-pink eyes.

usage: make-wallpaper.py [out.png] [--w 1920 --h 1200] [--variant night|day]
"""
import argparse, math, random, subprocess, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
P = dict(
    bg0="#121315", bg1="#1c1d21", bg2="#2a2b31", hair="#5a3a28", caramel="#e3c28c",
    cream="#fff4e6", orange="#fb9a2c", orange2="#ffc06a", yellow="#ffcf3f",
    rose="#ff4f6d", pink="#ff8fab", ink="#0d0d10",
)


def bandaid(x, y, w, rot, fill, ink=P["ink"], pad="#fff4e6", shadow=True):
    h = w * 0.34
    r = h / 2
    pw = w * 0.34
    holes = []
    for i in range(4):
        for j in range(2):
            hx = -pw / 2 + pw * (i + 0.5) / 4
            hy = -h * 0.22 + h * 0.44 * j
            holes.append(f'<circle cx="{hx:.1f}" cy="{hy:.1f}" r="{h*0.045:.1f}" fill="{ink}" opacity=".35"/>')
    sh = (f'<rect x="{-w/2+8:.1f}" y="{-h/2+10:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r:.1f}" '
          f'fill="{ink}" opacity=".55"/>') if shadow else ""
    dots = "".join(
        f'<circle cx="{sx:.1f}" cy="{sy:.1f}" r="{h*0.035:.1f}" fill="{ink}" opacity=".18"/>'
        for sx in (-w * 0.38, -w * 0.3, w * 0.3, w * 0.38) for sy in (-h * 0.15, h * 0.15))
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({rot:.1f})">{sh}'
            f'<rect x="{-w/2:.1f}" y="{-h/2:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r:.1f}" '
            f'fill="{fill}" stroke="{ink}" stroke-width="{max(3, w*0.022):.1f}"/>'
            f'<rect x="{-pw/2:.1f}" y="{-h*0.36:.1f}" width="{pw:.1f}" height="{h*0.72:.1f}" rx="{h*0.14:.1f}" '
            f'fill="{pad}" stroke="{ink}" stroke-width="{max(2, w*0.012):.1f}" opacity=".95"/>'
            + "".join(holes) + dots + '</g>')


def cross(x, y, w, rot, c1, c2):
    return bandaid(x, y, w, rot + 45, c1) + bandaid(x, y, w, rot - 45, c2)


def sparkle(x, y, s, color, rot=0):
    d = (f"M0,{-s} C{s*.12},{-s*.12} {s*.12},{-s*.12} {s},0 C{s*.12},{s*.12} {s*.12},{s*.12} 0,{s} "
         f"C{-s*.12},{s*.12} {-s*.12},{s*.12} {-s},0 C{-s*.12},{-s*.12} {-s*.12},{-s*.12} 0,{-s} Z")
    return f'<path transform="translate({x:.1f},{y:.1f}) rotate({rot})" d="{d}" fill="{color}"/>'


def img(name, x, y, w, rot=0, flip=False):
    """embed an asset PNG (centred on x,y, width w)"""
    import base64
    from PIL import Image as _I
    path = ROOT / "assets" / f"{name}.png"
    iw, ih = _I.open(path).size
    h = w * ih / iw
    data = base64.b64encode(path.read_bytes()).decode()
    fl = " scale(-1,1)" if flip else ""
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({rot}){fl}">'
            f'<image href="data:image/png;base64,{data}" x="{-w/2:.1f}" y="{-h/2:.1f}" width="{w:.1f}" height="{h:.1f}"/></g>')


def stripes(W, H, y, band, rot, n=26):
    sw = (W * 1.6) / n
    parts = []
    for i in range(n):
        c = P["orange"] if i % 2 == 0 else P["ink"]
        parts.append(f'<rect x="{-W*0.3 + i*sw:.1f}" y="{-band/2:.1f}" width="{sw+1:.1f}" height="{band:.1f}" '
                     f'fill="{c}" transform="skewX(-28)"/>')
    return (f'<g transform="translate({W/2:.1f},{y:.1f}) rotate({rot}) translate({-W/2:.1f},0)">'
            f'<rect x="{-W*0.3:.1f}" y="{-band/2+14:.1f}" width="{W*1.6:.1f}" height="{band:.1f}" fill="{P["ink"]}" opacity=".6"/>'
            f'<clipPath id="bandclip"><rect x="{-W*0.3:.1f}" y="{-band/2:.1f}" width="{W*1.6:.1f}" height="{band:.1f}"/></clipPath>'
            f'<g clip-path="url(#bandclip)">{"".join(parts)}</g>'
            f'<rect x="{-W*0.3:.1f}" y="{-band/2:.1f}" width="{W*1.6:.1f}" height="{band:.1f}" fill="none" '
            f'stroke="{P["cream"]}" stroke-width="5"/></g>')


def build(W, H, variant, seed=18):  # Oct 18th
    rnd = random.Random(seed)
    k = H / 1200
    night = variant == "night"
    bgA, bgB = (P["bg1"], P["bg0"]) if night else ("#ffe2bf", "#ffc98f")
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         f'<defs><radialGradient id="bg" cx="70%" cy="35%" r="90%"><stop offset="0" stop-color="{bgA}"/>'
         f'<stop offset="1" stop-color="{bgB}"/></radialGradient></defs>',
         f'<rect width="{W}" height="{H}" fill="url(#bg)"/>']
    # hoodie-fabric hatch
    hatch = P["hair"] if night else "#f3b273"
    for i in range(-H, W, int(34 * k)):
        o.append(f'<line x1="{i}" y1="{H}" x2="{i+H}" y2="0" stroke="{hatch}" stroke-width="{1.4*k:.1f}" opacity=".22"/>')
    # ghost lettering
    ghost = P["caramel"] if night else "#e8893a"
    o.append(f'<text x="{W*0.5:.0f}" y="{H*0.36:.0f}" text-anchor="middle" font-family="Gluten" font-weight="900" '
             f'font-size="{300*k:.0f}" fill="none" stroke="{ghost}" stroke-width="{3*k:.1f}" opacity=".28" '
             f'transform="rotate(-6 {W/2} {H*0.36})">GREMURIN</text>')
    # a Grem peeking from behind the striped sock band
    o.append(img("grem-peek", W * 0.47, H * 0.7 - 30 * k, 170 * k, -9))
    # striped sock band
    o.append(stripes(W, H, H * 0.74, 120 * k, -9))
    # tiny sparkles
    for _ in range(46):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        c = rnd.choice([P["yellow"], P["orange2"], P["pink"], P["cream"]])
        o.append(f'<g opacity="{rnd.uniform(.25,.7):.2f}">{sparkle(x, y, rnd.uniform(4, 11)*k, c, rnd.choice([0,15,45]))}</g>')
    # band-aids
    o.append(cross(W * 0.13, H * 0.2, 230 * k, 8, P["yellow"], P["orange"]))
    o.append(bandaid(W * 0.36, H * 0.93, 210 * k, -14, P["yellow"]))
    o.append(bandaid(W * 0.9, H * 0.9, 250 * k, 22, P["orange"]))
    o.append(cross(W * 0.6, H * 0.12, 150 * k, -10, P["orange2"], P["yellow"]))
    o.append(bandaid(W * 0.05, H * 0.62, 180 * k, 70, P["orange2"]))
    # eye sparkles (red-pink eyes)
    o.append(sparkle(W * 0.665, H * 0.27, 34 * k, P["rose"], 0))
    o.append(sparkle(W * 0.69, H * 0.33, 16 * k, P["pink"], 0))
    o.append(sparkle(W * 0.27, H * 0.55, 22 * k, P["rose"], 0))
    # the Grem, big, plus friends
    o.append(img("grem", W * 0.79, H * 0.36, 500 * k, 5))
    o.append(img("grem-eepy", W * 0.17, H * 0.9, 190 * k, -4))
    # wordmark
    tc = P["cream"] if night else P["ink"]
    o.append(f'<g transform="translate({W*0.08:.0f},{H*0.5:.0f}) rotate(-6)">'
             f'<text x="6" y="{8*k:.0f}" font-family="Gluten" font-weight="900" font-size="{150*k:.0f}" fill="{P["ink"]}">gigi</text>'
             f'<text x="0" y="0" font-family="Gluten" font-weight="900" font-size="{150*k:.0f}" fill="{P["orange"]}" '
             f'stroke="{P["ink"]}" stroke-width="{5*k:.1f}" paint-order="stroke">gigi</text>'
             f'<text x="{372*k:.0f}" y="{8*k:.0f}" font-family="Gluten" font-weight="900" font-size="{150*k:.0f}" fill="{P["ink"]}">murin</text>'
             f'<text x="{366*k:.0f}" y="0" font-family="Gluten" font-weight="900" font-size="{150*k:.0f}" fill="{P["yellow"]}" '
             f'stroke="{P["ink"]}" stroke-width="{5*k:.1f}" paint-order="stroke">murin</text>'
             f'<text x="{10*k:.0f}" y="{70*k:.0f}" font-family="Gluten" font-weight="600" font-size="{40*k:.0f}" fill="{P["rose"]}">'
             f'huh? but it was funny!</text></g>')
    o.append("</svg>")
    return "\n".join(o)


def build_portrait(W, H, variant, seed=18):
    """phone layout (e.g. 1080x2400 for the Hyprtile launcher): same motifs,
    stacked vertically so nothing is cut off on a tall screen."""
    rnd = random.Random(seed)
    k = W / 1080
    night = variant == "night"
    bgA, bgB = (P["bg1"], P["bg0"]) if night else ("#ffe2bf", "#ffc98f")
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         f'<defs><radialGradient id="bg" cx="55%" cy="30%" r="95%"><stop offset="0" stop-color="{bgA}"/>'
         f'<stop offset="1" stop-color="{bgB}"/></radialGradient></defs>',
         f'<rect width="{W}" height="{H}" fill="url(#bg)"/>']
    hatch = P["hair"] if night else "#f3b273"
    for i in range(-H, W, int(34 * k)):
        o.append(f'<line x1="{i}" y1="{H}" x2="{i+H}" y2="0" stroke="{hatch}" stroke-width="{1.4*k:.1f}" opacity=".22"/>')
    ghost = P["caramel"] if night else "#e8893a"
    o.append(f'<text x="{W*0.5:.0f}" y="{H*0.5:.0f}" text-anchor="middle" font-family="Gluten" font-weight="900" '
             f'font-size="{250*k:.0f}" fill="none" stroke="{ghost}" stroke-width="{3*k:.1f}" opacity=".22" '
             f'transform="rotate(-80 {W/2} {H*0.5})">GREMURIN</text>')
    o.append(img("grem-peek", W * 0.62, H * 0.765 - 40 * k, 210 * k, -9))
    o.append(stripes(W, H, H * 0.8, 130 * k, -9))
    for _ in range(60):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        c = rnd.choice([P["yellow"], P["orange2"], P["pink"], P["cream"]])
        o.append(f'<g opacity="{rnd.uniform(.25,.7):.2f}">{sparkle(x, y, rnd.uniform(5, 13)*k, c, rnd.choice([0,15,45]))}</g>')
    o.append(cross(W * 0.16, H * 0.1, 260 * k, 8, P["yellow"], P["orange"]))
    o.append(cross(W * 0.86, H * 0.17, 170 * k, -10, P["orange2"], P["yellow"]))
    o.append(bandaid(W * 0.95, H * 0.6, 230 * k, 70, P["orange2"]))
    o.append(bandaid(W * 0.08, H * 0.68, 200 * k, -60, P["yellow"]))
    o.append(bandaid(W * 0.66, H * 0.95, 260 * k, -14, P["orange"]))
    o.append(sparkle(W * 0.8, H * 0.26, 40 * k, P["rose"], 0))
    o.append(sparkle(W * 0.86, H * 0.3, 18 * k, P["pink"], 0))
    o.append(sparkle(W * 0.14, H * 0.44, 26 * k, P["rose"], 0))
    o.append(img("grem", W * 0.5, H * 0.33, 640 * k, 4))
    o.append(img("grem-eepy", W * 0.2, H * 0.92, 230 * k, -4))
    fs = 190 * k
    def word(txt, x, y, fill):
        return (f'<text x="{x+7*k:.0f}" y="{y+9*k:.0f}" text-anchor="middle" font-family="Gluten" font-weight="900" '
                f'font-size="{fs:.0f}" fill="{P["ink"]}">{txt}</text>'
                f'<text x="{x:.0f}" y="{y:.0f}" text-anchor="middle" font-family="Gluten" font-weight="900" '
                f'font-size="{fs:.0f}" fill="{fill}" stroke="{P["ink"]}" stroke-width="{6*k:.1f}" '
                f'paint-order="stroke">{txt}</text>')
    o.append(f'<g transform="rotate(-6 {W/2} {H*0.56})">'
             + word("gigi", W * 0.4, H * 0.545, P["orange"])
             + word("murin", W * 0.56, H * 0.545 + fs * 0.85, P["yellow"])
             + f'<text x="{W*0.5:.0f}" y="{H*0.545 + fs*1.4:.0f}" text-anchor="middle" font-family="Gluten" '
               f'font-weight="600" font-size="{52*k:.0f}" fill="{P["rose"]}">huh? but it was funny!</text></g>')
    o.append("</svg>")
    return "\n".join(o)


def make_lock(W, H, wall, name="gremurin-lock", grem=True):
    """lock background: the wallpaper blurred + dimmed, sock band at the
    bottom and the eepy grem above the centre (hyprlock draws the rest)."""
    lock = ROOT / "wallpapers/lock" / f"{name}.png"
    lock.parent.mkdir(exist_ok=True)
    k = H / 1200
    tmp = lock.with_suffix(".bg.png")
    subprocess.run(["magick", str(wall), "-blur", "0x18", "-fill", "#121315", "-colorize", "45%", str(tmp)], check=True)
    import base64
    bg = base64.b64encode(tmp.read_bytes()).decode()
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">'
           f'<image href="data:image/png;base64,{bg}" width="{W}" height="{H}"/>'
           + stripes(W, H, H - 70 * k, 70 * k, 0, n=40).replace("bandclip", "lockclip")
           + (img("grem-eepy", W / 2, H / 2 - 165 * k, 300 * k, 0) if grem else "") + "</svg>")
    sv = lock.with_suffix(".svg")
    sv.write_text(svg)
    subprocess.run(["rsvg-convert", str(sv), "-o", str(lock)], check=True)
    tmp.unlink(); sv.unlink()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("out", nargs="?", default=str(ROOT / "wallpapers/gremurin-night.png"))
    ap.add_argument("--w", type=int, default=1920)
    ap.add_argument("--h", type=int, default=1200)
    ap.add_argument("--variant", default="night", choices=["night", "day"])
    a = ap.parse_args()
    out = pathlib.Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    svg = out.with_suffix(".svg")
    svg.write_text((build_portrait if a.h > a.w else build)(a.w, a.h, a.variant))
    subprocess.run(["rsvg-convert", "-w", str(a.w), "-h", str(a.h), str(svg), "-o", str(out)], check=True)
    print(out)
    # flat sock band for the lock screen
    W, H = 3000, 110
    band = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">'
            + stripes(W, H, H / 2, 90, 0, n=60).replace("bandclip", "lockclip") + "</svg>")
    sp = ROOT / "assets/lock-sock.svg"
    sp.write_text(band)
    subprocess.run(["rsvg-convert", str(sp), "-o", str(ROOT / "assets/lock-sock.png")], check=True)
    if a.variant == "night":
        make_lock(a.w, a.h, out)
        make_lock(a.w, a.h, out, "gremurin-login", grem=False)   # SDDM draws its own grem

