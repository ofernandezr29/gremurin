#!/usr/bin/env python3
"""gremurin boot look: the GRUB carousel theme, the Plymouth animation and the
UKI splash, in the rice's «Gigi real» look (2026-11-26): charcoal, the hood's orange band
with the silver zipper and jagged teeth, the red lining, the black X tape + yellow patch,
and real Gigi art (assets/gigi/gigi-peek.png, a fan-art cutout) peeking over the cards.

  python3 boot/build.py          -> boot/build/{grub/gremurin, plymouth/gremurin, splash.bmp}

GRUB can only list entries vertically, so the theme shows ONE entry at a time:
each menu entry gets its own icon class (gslotN) and that icon is a full-width
strip with every card laid out horizontally and entry N centred.  Moving the
selection swaps the strip, so the cards "slide".  The strips depend on the
entries, so they are composed at grub-mkconfig time by boot/grub/gremurin-menu.py
from the card art made here (cards/*.png + cards/meta.json).
"""
import base64, importlib.util, json, math, pathlib, random, shutil, subprocess, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
BOOT = ROOT / "boot"
OUT = BOOT / "build"
spec = importlib.util.spec_from_file_location("wall", ROOT / "scripts/make-wallpaper.py")
W_ = importlib.util.module_from_spec(spec); spec.loader.exec_module(W_)
P, bandaid, sparkle, stripes = W_.P, W_.bandaid, W_.sparkle, W_.stripes
INK, CREAM = P["ink"], P["cream"]
P = dict(P, red="#c8172f", silver="#c9ccd3", blonde="#f3d9a4", tape="#1a1a1e")

TMP = pathlib.Path(tempfile.mkdtemp(prefix="gremboot-"))


def render(svg, out, w=None, h=None):
    src = TMP / (pathlib.Path(out).stem + ".svg")
    src.write_text(svg)
    cmd = ["rsvg-convert", str(src), "-o", str(out)]
    if w: cmd += ["-w", str(w)]
    if h: cmd += ["-h", str(h)]
    subprocess.run(cmd, check=True)


def svg(w, h, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="0 0 {w} {h}">{body}</svg>')


def asset(name, x, y, w, rot=0):
    """embed one of assets/*.png centred on x,y (name may have a subdir: "gigi/gigi-peek")"""
    from PIL import Image
    path = ROOT / "assets" / f"{name}.png"
    iw, ih = Image.open(path).size
    h = w * ih / iw
    data = base64.b64encode(path.read_bytes()).decode()
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({rot})"><image href="data:image/png;base64,{data}" '
            f'x="{-w/2:.1f}" y="{-h/2:.1f}" width="{w:.1f}" height="{h:.1f}"/></g>')


def peek(name, x, bottom, w, rot=0):
    """a Gigi cutout standing on a line: centred on x, its bottom edge at `bottom`"""
    from PIL import Image
    iw, ih = Image.open(ROOT / "assets" / f"{name}.png").size
    return asset(name, x, bottom - w * ih / iw / 2, w, rot)


def xtape(x, y, k=1.0, rot=0, oval=True):
    """the black X tape on her hood, with the yellow oval patch under it (Hood.qml)"""
    o = f'<g transform="translate({x:.1f},{y:.1f}) rotate({rot}) scale({k:.3f})">'
    if oval:
        o += f'<ellipse cx="4" cy="6" rx="26" ry="12" fill="{P["yellow"]}" stroke="{INK}" stroke-width="1.6"/>'
    for a in (41, -41):
        o += (f'<g transform="rotate({a})"><rect x="-12.5" y="-2" width="28" height="7" fill="#000" opacity=".35"/>'
              f'<rect x="-14" y="-3.5" width="28" height="7" fill="{P["tape"]}"/>'
              f'<rect x="-14" y="-3.5" width="28" height="2" fill="#fff" opacity=".12"/></g>')
    return o + "</g>"


def fang_tag(x, y, k=1.0, rot=-10):
    """the little cream tag with the fang and the red dot"""
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({rot}) scale({k:.3f})">'
            f'<rect x="-8" y="-7" width="20" height="18" fill="{INK}"/>'
            f'<rect x="-10" y="-9" width="20" height="18" fill="{CREAM}" stroke="{INK}" stroke-width="1.4"/>'
            f'<path d="M-6 -2Q-1 3 4 -2" fill="none" stroke="{INK}" stroke-width="1.4"/>'
            f'<path d="M-3 .2L-1.6 3.8L-.2 .9Z" fill="#fff" stroke="{INK}" stroke-width=".9"/>'
            f'<circle cx="5" cy="-4.5" r="1.6" fill="{P["red"]}"/></g>')


TW, TD = [34, 24, 40, 28, 30], [1, 0.7, 1.2, 0.8, 0.95]   # tooth widths/depths, as in Hood.qml


def hood_edge(W, y, k=1.0, flip=False):
    """the hood's edge across the whole width at height y: orange fabric above (below if flip),
    a silver zipper strip and the irregular jagged teeth hanging off it, with a hard ink shadow.
    returns the svg; the fabric itself is drawn by the caller."""
    z, depth, sh = 6 * k, 15 * k, 5 * k
    pts, x, i = [(0, z)], 0, 0
    while x < W:
        w = TW[i % 5] * k
        pts += [(x + w * 0.45, z + depth * TD[i % 5]), (x + w, z)]
        x += w; i += 1
    poly = lambda dx, dy: " ".join(f"{px + dx:.1f},{py + dy:.1f}" for px, py in pts)
    teeth = "".join(f'<rect x="{xx + 1:.1f}" y="{(0.8 if j % 2 else 2.2) * k:.1f}" width="{3.4*k:.1f}" height="{3*k:.1f}" '
                    f'fill="{P["silver"]}"/>' for j, xx in enumerate(range(0, int(W) + 6, max(1, int(6 * k)))))
    g = (f'<polygon points="{poly(sh, sh)}" fill="{INK}"/>'
         f'<polygon points="{poly(0, 0)}" fill="#dc8726" stroke="{INK}" stroke-width="{2*k:.1f}" stroke-linejoin="round"/>'
         f'<rect x="-2" y="0" width="{W + 4}" height="{z:.1f}" fill="{P["bg2"]}"/>{teeth}'
         f'<path d="M0 0H{W}M0 {z:.1f}H{W}" stroke="{INK}" stroke-width="{1.8*k:.1f}"/>')
    tr = f"translate(0,{y:.1f}) scale(1,-1)" if flip else f"translate(0,{y:.1f})"
    return f'<g transform="{tr}">{g}</g>'


def hood_band(W, h, k=1.0):
    """the hood's orange band along the top edge (stitch line, red lining peeking at the top)"""
    o = (f'<rect x="0" y="0" width="{W}" height="{h}" fill="{P["orange"]}"/>'
         f'<rect x="0" y="0" width="{W}" height="{5*k:.1f}" fill="{P["red"]}"/>'
         f'<line x1="20" y1="{h - 12*k:.1f}" x2="{W-20}" y2="{h - 12*k:.1f}" stroke="{INK}" stroke-opacity=".35" '
         f'stroke-width="{2*k:.1f}" stroke-dasharray="{10*k:.0f} {8*k:.0f}"/>')
    return o + hood_edge(W, h, k)


# ---------------------------------------------------------------- icons
# each icon draws into a 200x200 box; `bg` is the card colour (for cut-outs)
S = 6  # ink stroke


def i_arch(bg):
    d = ("M100,12 C114,44 150,118 188,188 C164,174 142,166 129,162 C129,138 118,120 100,119 "
         "C82,120 71,138 71,162 C58,166 36,174 12,188 C50,118 86,44 100,12 Z")
    return (f'<path d="{d}" fill="{P["orange"]}" stroke="{INK}" stroke-width="{S}" stroke-linejoin="round"/>'
            f'<path d="M134,84 C120,92 104,94 90,90" fill="none" stroke="{bg}" stroke-width="7" stroke-linecap="round"/>'
            f'<path d="M96,40 C88,58 80,74 70,92" fill="none" stroke="{P["orange2"]}" stroke-width="7" '
            f'stroke-linecap="round" opacity=".9"/>')


def i_windows(bg):
    panes = [("30,50 92,42 92,96 30,96", P["orange"]), ("104,40 172,30 172,96 104,96", P["yellow"]),
             ("30,108 92,108 92,162 30,154", P["rose"]), ("104,108 172,108 172,174 104,164", P["orange2"])]
    return "".join(f'<polygon points="{p}" fill="{c}" stroke="{INK}" stroke-width="{S}" stroke-linejoin="round"/>'
                   for p, c in panes)


def i_ubuntu(bg):
    o = [f'<circle cx="100" cy="100" r="62" fill="none" stroke="{INK}" stroke-width="36"/>',
         f'<circle cx="100" cy="100" r="62" fill="none" stroke="{P["orange"]}" stroke-width="24"/>']
    for a in (0, 120, 240):
        x, y = 100 + 70 * math.cos(math.radians(a - 30)), 100 + 70 * math.sin(math.radians(a - 30))
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="30" fill="{bg}"/>')
        o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="19" fill="{P["rose"]}" stroke="{INK}" stroke-width="{S}"/>')
    return "".join(o)


def i_fedora(bg):
    return (f'<path d="M100,20 A80,80 0 1 1 20,100 L20,40 A20,20 0 0 1 40,20 Z" fill="{P["rose"]}" '
            f'stroke="{INK}" stroke-width="{S}" stroke-linejoin="round"/>'
            f'<path d="M126,62 C126,50 116,44 106,44 C94,44 86,52 86,66 L86,150 C86,160 78,166 68,166" '
            f'fill="none" stroke="{CREAM}" stroke-width="18" stroke-linecap="round"/>'
            f'<path d="M64,98 L120,98" stroke="{CREAM}" stroke-width="18" stroke-linecap="round"/>')


def i_debian(bg):
    pts = []
    for i in range(0, 260):
        t = i / 259
        a = math.radians(-40 + t * 560)
        r = 74 - 56 * t
        pts.append(f"{100 + r*math.cos(a):.1f},{100 + r*math.sin(a):.1f}")
    d = "M" + " L".join(pts)
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="30" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="{P["rose"]}" stroke-width="18" stroke-linecap="round"/>')


def i_linux(bg):
    return (f'<rect x="18" y="38" width="164" height="124" rx="18" fill="{P["bg1"]}" stroke="{INK}" stroke-width="{S}"/>'
            f'<rect x="18" y="38" width="164" height="30" rx="14" fill="{P["orange"]}" stroke="{INK}" stroke-width="{S}"/>'
            + "".join(f'<circle cx="{x}" cy="53" r="6" fill="{c}"/>' for x, c in ((40, INK), (60, INK), (80, INK)))
            + f'<path d="M44,96 L70,116 L44,136" fill="none" stroke="{P["yellow"]}" stroke-width="12" '
              f'stroke-linecap="round" stroke-linejoin="round"/>'
              f'<path d="M84,138 L130,138" stroke="{P["yellow"]}" stroke-width="12" stroke-linecap="round"/>')


def i_usb(bg):
    return (f'<g transform="rotate(-30 100 100)">'
            f'<rect x="72" y="16" width="56" height="54" rx="6" fill="{CREAM}" stroke="{INK}" stroke-width="{S}"/>'
            f'<rect x="84" y="32" width="12" height="12" fill="{INK}"/><rect x="104" y="32" width="12" height="12" fill="{INK}"/>'
            f'<rect x="58" y="66" width="84" height="118" rx="22" fill="{P["orange"]}" stroke="{INK}" stroke-width="{S}"/>'
            f'<circle cx="100" cy="150" r="12" fill="{P["yellow"]}" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M76,92 L76,128" stroke="{P["orange2"]}" stroke-width="8" stroke-linecap="round"/></g>')


def gear(cx, cy, r, teeth, fill):
    pts = []
    for i in range(teeth * 4):
        a = math.radians(i * 360 / (teeth * 4))
        rr = r if (i % 4) in (0, 1) else r * 0.78
        pts.append(f"{cx + rr*math.cos(a):.1f},{cy + rr*math.sin(a):.1f}")
    return (f'<polygon points="{" ".join(pts)}" fill="{fill}" stroke="{INK}" stroke-width="{S}" stroke-linejoin="round"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r*0.32:.1f}" fill="{CREAM}" stroke="{INK}" stroke-width="{S}"/>')


def i_firmware(bg):
    return gear(100, 96, 76, 9, P["silver"]) + xtape(112, 112, 2.3, 0, oval=False)


def i_reboot(bg):
    a0, a1, r = math.radians(-60), math.radians(240), 62
    x0, y0 = 100 + r*math.cos(a0), 100 + r*math.sin(a0)
    x1, y1 = 100 + r*math.cos(a1), 100 + r*math.sin(a1)
    arc = f"M{x0:.1f},{y0:.1f} A{r},{r} 0 1 1 {x1:.1f},{y1:.1f}"
    head = f"{x0+30:.1f},{y0-8:.1f} {x0-14:.1f},{y0-34:.1f} {x0-8:.1f},{y0+20:.1f}"
    return (f'<path d="{arc}" fill="none" stroke="{INK}" stroke-width="34" stroke-linecap="round"/>'
            f'<path d="{arc}" fill="none" stroke="{P["orange"]}" stroke-width="22" stroke-linecap="round"/>'
            f'<polygon points="{head}" fill="{P["orange"]}" stroke="{INK}" stroke-width="{S}" stroke-linejoin="round"/>'
            + sparkle(100, 100, 22, P["yellow"]))


def i_poweroff(bg):
    r = 60
    a0, a1 = math.radians(-60), math.radians(240)
    arc = (f"M{100 + r*math.cos(a0):.1f},{108 + r*math.sin(a0):.1f} A{r},{r} 0 1 1 "
           f"{100 + r*math.cos(a1):.1f},{108 + r*math.sin(a1):.1f}")
    o = ""
    for col, w in ((INK, 34), (P["rose"], 22)):
        o += (f'<path d="{arc}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>'
              f'<path d="M100,30 L100,104" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>')
    return o


ICONS = dict(arch=i_arch, windows=i_windows, ubuntu=i_ubuntu, fedora=i_fedora, debian=i_debian,
             linux=i_linux, usb=i_usb, firmware=i_firmware, reboot=i_reboot, poweroff=i_poweroff)


def icon(kind, bg, fallback=False):
    body = ICONS[kind](bg)
    if fallback:  # patched up: the X tape across the logo
        body += xtape(118, 124, 2.6, 8, oval=False)
    return body


# ---------------------------------------------------------------- cards
# selected card (canvas includes room for Gigi peeking over the top + shadow)
SEL = dict(w=520, h=700, card=(40, 150, 440, 500), icon=(260, 330, 250), radius=36,
           title=dict(y=545, size=48, color=INK, font="Gluten-Bold.ttf", maxw=400),
           sub=dict(y=598, size=27, color=P["hair"], font="Gluten-SemiBold.ttf", maxw=400))
SIDE = dict(w=340, h=460, card=(20, 40, 300, 380), icon=(170, 180, 170), radius=28,
            title=dict(y=355, size=34, color=P["caramel"], font="Gluten-Bold.ttf", maxw=270),
            sub=None)


def card(kind, sel, fallback=False):
    g = SEL if sel else SIDE
    x, y, w, h = g["card"]
    cx, cy, isz = g["icon"]
    r = g["radius"]
    bg = CREAM if sel else P["bg2"]
    o = []
    if sel:
        o.append(f'<rect x="{x+16}" y="{y+18}" width="{w}" height="{h}" rx="{r}" fill="{INK}"/>')
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{bg}" stroke="{P["orange"]}" stroke-width="10"/>')
        # the red hood lining inside the orange edge
        o.append(f'<rect x="{x+9}" y="{y+9}" width="{w-18}" height="{h-18}" rx="{r-8}" fill="none" '
                 f'stroke="{P["red"]}" stroke-width="5"/>')
        o.append(f'<rect x="{x+20}" y="{y+20}" width="{w-40}" height="{h-40}" rx="{r-14}" fill="none" '
                 f'stroke="{P["hair"]}" stroke-width="2.5" stroke-dasharray="12 9" opacity=".5"/>')
        # Gigi peeks over the card, hands on its edge (ducked behind it on the power-off card)
        if kind == "poweroff":
            o.insert(0, peek("apps/gigi-duck", x + w / 2, y + 26, 250))
        else:
            o.append(peek("gigi/gigi-peek", x + w / 2, y + 14, 340))
    else:
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{bg}" stroke="{P["hair"]}" stroke-width="5"/>')
    k = isz / 200
    o.append(f'<g transform="translate({cx - isz/2:.1f},{cy - isz/2:.1f}) scale({k:.4f})"'
             + ('' if sel else ' opacity=".55"') + f'>{icon(kind, bg, fallback)}</g>')
    if sel:
        o.append(xtape(x + w - 58, y + 78, 2.0, 0))
        o.append(fang_tag(x + 58, y + 82, 1.9, -10))
    return svg(g["w"], g["h"], "".join(o))


# ---------------------------------------------------------------- backgrounds
WIDTH, HEIGHT = 1920, 1200


def backdrop(seed, ghost_y=0.30, band=True):
    rnd = random.Random(seed)
    o = [f'<defs><radialGradient id="bg" cx="50%" cy="40%" r="80%"><stop offset="0" stop-color="{P["bg1"]}"/>'
         f'<stop offset="1" stop-color="{P["bg0"]}"/></radialGradient></defs>',
         f'<rect width="{WIDTH}" height="{HEIGHT}" fill="url(#bg)"/>']
    # charcoal jacket: a faint dot weave (like the apps' floor) instead of the old hatching
    o.append(f'<defs><pattern id="weave" width="22" height="22" patternUnits="userSpaceOnUse">'
             f'<circle cx="11" cy="11" r="1.6" fill="{P["caramel"]}" opacity=".13"/></pattern></defs>'
             f'<rect width="{WIDTH}" height="{HEIGHT}" fill="url(#weave)"/>')
    o.append(f'<text x="{WIDTH/2}" y="{HEIGHT*ghost_y:.0f}" text-anchor="middle" font-family="Gluten" font-weight="900" '
             f'font-size="330" fill="none" stroke="{P["silver"]}" stroke-width="3" opacity=".09" '
             f'transform="rotate(-5 {WIDTH/2} {HEIGHT*ghost_y:.0f})">GREMURIN</text>')
    for _ in range(40):
        x, y = rnd.uniform(0, WIDTH), rnd.uniform(110, HEIGHT - 130)
        c = rnd.choice([P["yellow"], P["orange2"], P["rose"], CREAM])
        o.append(f'<g opacity="{rnd.uniform(.15,.45):.2f}">{sparkle(x, y, rnd.uniform(4, 9), c, rnd.choice([0, 15, 45]))}</g>')
    # the hood across the top; the jacket's orange hem along the bottom, teeth pointing up
    o.append(hood_band(WIDTH, 44, 1.6))
    if band:
        o.append(f'<rect x="0" y="{HEIGHT-44}" width="{WIDTH}" height="44" fill="{P["orange"]}"/>')
        o.append(hood_edge(WIDTH, HEIGHT - 44, 1.6, flip=True))
    return o


def grub_background():
    o = backdrop(18)
    o.append(xtape(150, 170, 3.4, -8))
    o.append(fang_tag(1790, 175, 3.6, 12))
    # Gigi peeking over the bottom hem, bottom-right
    o.append(peek("gigi/gigi-peek", 1700, HEIGHT - 40, 330))
    # title
    o.append(f'<g transform="translate({WIDTH/2},150) rotate(-2)">'
             f'<text x="6" y="8" text-anchor="middle" font-family="Gluten" font-weight="900" font-size="74" fill="{INK}">what are we booting?</text>'
             f'<text x="0" y="0" text-anchor="middle" font-family="Gluten" font-weight="900" font-size="74" fill="{P["yellow"]}" '
             f'stroke="{INK}" stroke-width="5" paint-order="stroke">what are we booting?</text>'
             f'<text x="0" y="52" text-anchor="middle" font-family="Gluten" font-weight="600" font-size="30" '
             f'fill="{P["rose"]}">huh? pick one, it\'ll be funny!</text></g>')
    # key hints as little stickers
    keys = [("↑", "↓", "slide"), ("⏎", None, "boot"), ("e", None, "edit"), ("c", None, "console")]
    x = WIDTH / 2 - 400
    hints = []
    for a, b, label in keys:
        for ch in (a, b):
            if ch is None: continue
            hints.append(f'<rect x="{x+4}" y="{990+5}" width="44" height="44" rx="10" fill="{INK}"/>'
                         f'<rect x="{x}" y="990" width="44" height="44" rx="10" fill="{CREAM}" stroke="{INK}" stroke-width="3"/>'
                         f'<text x="{x+22}" y="1021" text-anchor="middle" font-family="Gluten" font-weight="800" '
                         f'font-size="26" fill="{INK}">{ch}</text>')
            x += 52
        hints.append(f'<text x="{x+10}" y="1022" font-family="Gluten" font-weight="600" font-size="28" '
                     f'fill="{P["caramel"]}">{label}</text>')
        x += 40 + len(label) * 15 + 46
    # centre the hint row
    width = x - (WIDTH / 2 - 400) - 46
    o.append(f'<g transform="translate({(WIDTH - width)/2 - (WIDTH/2 - 400):.1f},0)">{"".join(hints)}</g>')
    return svg(WIDTH, HEIGHT, "".join(o))


THEME = """# gremurin GRUB theme -- generated by boot/build.py, edit that instead.
# one entry at a time: every entry has its own icon (icons/gslotN.png, made by
# gremurin-menu.py during grub-mkconfig) showing all the cards with that one in
# the middle; the entry's own text is pushed outside the menu box and clipped.
title-text: ""
desktop-image: "background.png"
desktop-color: "{bg0}"
terminal-font: "ComicShannsMono Nerd Font Mono Regular 22"
terminal-left: "6%"
terminal-top: "12%"
terminal-width: "88%"
terminal-height: "76%"
terminal-box: "term_*.png"

+ boot_menu {{
    left = 50%-960
    top = 210
    width = 1920
    height = 740
    item_font = "Gluten Bold 36"
    selected_item_font = "Gluten Bold 36"
    item_color = "{bg0}"
    selected_item_color = "{bg0}"
    item_height = 740
    item_padding = 0
    item_spacing = 0
    icon_width = 1920
    icon_height = 740
    item_icon_space = 200
    scrollbar = false
}}

+ label {{
    id = "__timeout__"
    left = 50%-300
    top = 1062
    width = 600
    height = 40
    align = "center"
    color = "{yellow}"
    font = "Gluten Bold 30"
    text = "booting in %d s... no take-backs!"
}}
"""

# fallback when the strips could not be made: a plain vertical list with the per-kind icons
PLAIN = """# gremurin GRUB theme, plain list (used only if gremurin-menu.py could not draw the strips)
title-text: ""
desktop-image: "background.png"
desktop-color: "{bg0}"
terminal-font: "ComicShannsMono Nerd Font Mono Regular 22"
terminal-box: "term_*.png"

+ boot_menu {{
    left = 50%-420
    top = 260
    width = 840
    height = 680
    item_font = "Gluten Bold 36"
    selected_item_font = "Gluten Bold 36"
    item_color = "{caramel}"
    selected_item_color = "{ink}"
    item_height = 84
    item_padding = 14
    item_spacing = 26
    icon_width = 72
    icon_height = 72
    item_icon_space = 22
    selected_item_pixmap_style = "sel_*.png"
    scrollbar = false
}}

+ label {{
    id = "__timeout__"
    left = 50%-300
    top = 1062
    width = 600
    height = 40
    align = "center"
    color = "{yellow}"
    font = "Gluten Bold 30"
    text = "booting in %d s..."
}}
"""


def nine_slice(prefix, outdir, size, radius, fill, stroke, sw):
    """GRUB pixmap boxes: prefix_{nw,n,ne,w,c,e,sw,s,se}.png from one rounded rect"""
    from PIL import Image
    big = TMP / f"{prefix}-box.png"
    n = size * 3
    render(svg(n, n, f'<rect x="{sw/2}" y="{sw/2}" width="{n-sw}" height="{n-sw}" rx="{radius}" '
                     f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'), big)
    im = Image.open(big)
    names = [["nw", "n", "ne"], ["w", "c", "e"], ["sw", "s", "se"]]
    for r in range(3):
        for c in range(3):
            im.crop((c*size, r*size, (c+1)*size, (r+1)*size)).save(outdir / f"{prefix}_{names[r][c]}.png")


def build_grub():
    d = OUT / "grub/gremurin"
    if d.exists(): shutil.rmtree(d)
    (d / "cards").mkdir(parents=True)
    (d / "icons").mkdir()
    render(grub_background(), d / "background.png")
    kinds = list(ICONS)
    for kind in kinds:
        for fb in (False, True):
            if fb and kind not in ("arch", "ubuntu", "fedora", "debian", "linux"):
                continue
            tag = kind + ("-fallback" if fb else "")
            render(card(kind, True, fb), d / "cards" / f"{tag}-sel.png")
            render(card(kind, False, fb), d / "cards" / f"{tag}-side.png")
            # small icon for the plain theme
            render(svg(200, 200, icon(kind, CREAM, fb)), d / "icons" / f"g{tag}.png", 72, 72)
    meta = dict(width=1920, height=740, sel=SEL, side=SIDE, step1=480, step2=850,
                centre_y=400, dots_y=716, colors=P)
    (d / "cards/meta.json").write_text(json.dumps(meta, indent=1))
    for f in ("Gluten-Bold.ttf", "Gluten-SemiBold.ttf"):
        shutil.copy(BOOT / "fonts" / f, d / "cards" / f)
    # GRUB fonts
    for ttf, size, name in (("Gluten-Bold.ttf", 30, "gluten_bold_30"), ("Gluten-Bold.ttf", 36, "gluten_bold_36")):
        subprocess.run(["grub-mkfont", "-s", str(size), "-n", "Gluten", "-o", str(d / f"{name}.pf2"),
                        str(BOOT / "fonts" / ttf)], check=True)
    mono = subprocess.run(["fc-match", "-f", "%{file}", "ComicShannsMono Nerd Font Mono"],
                          capture_output=True, text=True).stdout.strip()
    subprocess.run(["grub-mkfont", "-s", "22", "-n", "ComicShannsMono Nerd Font Mono", "-r", "0x20-0x7e,0xa0-0x24f,0x2190-0x21ff,0x2500-0x259f",
                    "-o", str(d / "comicshanns_22.pf2"), mono], check=True)
    (d / "theme.txt").write_text(THEME.format(**P))
    (d / "plain.txt").write_text(PLAIN.format(**P))
    nine_slice("sel", d, 24, 18, CREAM, P["orange"], 6)
    nine_slice("term", d, 24, 18, P["bg0"], P["orange"], 5)
    # the plain theme's own picture: same backdrop without the hint row
    return d


# ---------------------------------------------------------------- plymouth
TILE = dict(w=260, h=320)
MOTIFS = ["gigi", "arch", "xtape", "eye", "zip", "fang", "star", "duck"]


def motif(name, bg):
    if name == "arch": return i_arch(bg)
    if name == "xtape": return xtape(96, 96, 3.3, 0)
    if name == "fang": return fang_tag(100, 100, 6.2, -8)
    if name == "zip":   # the zipper pull hanging off its slider
        return (f'<rect x="40" y="22" width="120" height="26" fill="{P["bg2"]}" stroke="{INK}" stroke-width="{S}"/>'
                + "".join(f'<rect x="{46 + i*14}" y="{28 + (i % 2) * 6}" width="9" height="9" fill="{P["silver"]}"/>' for i in range(8))
                + f'<rect x="78" y="14" width="44" height="46" rx="10" fill="{P["silver"]}" stroke="{INK}" stroke-width="{S}"/>'
                f'<rect x="84" y="56" width="32" height="118" rx="16" fill="{P["silver"]}" stroke="{INK}" stroke-width="{S}"/>'
                f'<rect x="93" y="72" width="14" height="74" rx="7" fill="{P["bg1"]}" stroke="{INK}" stroke-width="3"/>')
    if name == "eye":
        return (f'<ellipse cx="100" cy="100" rx="78" ry="54" fill="{CREAM}" stroke="{INK}" stroke-width="{S}"/>'
                f'<circle cx="100" cy="100" r="38" fill="{P["rose"]}" stroke="{INK}" stroke-width="{S}"/>'
                f'<circle cx="100" cy="100" r="16" fill="{INK}"/><circle cx="88" cy="88" r="9" fill="#fff"/>'
                + sparkle(166, 40, 20, P["pink"]))
    if name == "star":
        return sparkle(100, 100, 80, P["yellow"]) + sparkle(150, 46, 24, P["rose"]) + sparkle(46, 156, 16, P["pink"])
    return ""


def tile(name, lit):
    w, h = TILE["w"], TILE["h"]
    bg = CREAM if lit else P["bg2"]
    o = []
    if lit:
        o.append(f'<rect x="20" y="22" width="{w-30}" height="{h-30}" rx="28" fill="{INK}"/>')
        o.append(f'<rect x="6" y="6" width="{w-30}" height="{h-30}" rx="28" fill="{bg}" stroke="{P["orange"]}" stroke-width="8"/>')
        o.append(f'<rect x="13" y="13" width="{w-44}" height="{h-44}" rx="22" fill="none" stroke="{P["red"]}" stroke-width="4"/>')
    else:
        o.append(f'<rect x="6" y="6" width="{w-30}" height="{h-30}" rx="28" fill="{bg}" stroke="{P["hair"]}" stroke-width="5"/>')
    cx, cy = (w - 24) / 2 + 3, (h - 24) / 2 + 3
    if name in ("gigi", "duck"):
        file = {"gigi": "gigi/gigi-head", "duck": "apps/gigi-duck"}[name]
        o.append(f'<g opacity="{1 if lit else .5}">{asset(file, cx, cy, 200)}</g>')
    else:
        o.append(f'<g transform="translate({cx-85:.1f},{cy-85:.1f}) scale(.85)" opacity="{1 if lit else .5}">{motif(name, bg)}</g>')
    return svg(w, h, "".join(o))


def caption(text, dots, color):
    w, h = 900, 80
    t = text + "." * dots
    return svg(w, h, f'<text x="{w/2 - 330}" y="58" font-family="Gluten" font-weight="800" font-size="48" fill="{INK}" '
                     f'transform="translate(4 5)">{t}</text>'
                     f'<text x="{w/2 - 330}" y="58" font-family="Gluten" font-weight="800" font-size="48" fill="{color}" '
                     f'stroke="{INK}" stroke-width="4" paint-order="stroke">{t}</text>')


def build_plymouth():
    d = OUT / "plymouth/gremurin"
    if d.exists(): shutil.rmtree(d)
    d.mkdir(parents=True)
    o = backdrop(1018, ghost_y=0.25)
    o.append(xtape(150, 190, 3.2, -8))
    o.append(fang_tag(1780, 200, 3.4, 12))
    render(svg(WIDTH, HEIGHT, "".join(o)), d / "background.png")
    for m in MOTIFS:
        render(tile(m, True), d / f"tile-{m}-lit.png")
        render(tile(m, False), d / f"tile-{m}-dim.png")
    for i in range(4):
        render(caption("waking Gigi up", i, P["yellow"]), d / f"wake-{i}.png")
        render(caption("nap time, see you", i, P["orange2"]), d / f"nap-{i}.png")
    # progress: an open zipper (silver teeth on dark tape); the fill is the orange fabric closing
    # over it, scaled by the script, and Gigi's head rides the zipper pull
    tw, th = 700, 56
    teeth = "".join(f'<rect x="{14 + i*9}" y="{22 + (i % 2) * 5}" width="6" height="7" fill="{P["silver"]}" opacity=".85"/>'
                    for i in range((tw - 40) // 9))
    render(svg(tw, th + 8, f'<rect x="5" y="9" width="{tw-8}" height="{th-6}" rx="{(th-6)/2}" fill="{INK}"/>'
                          f'<rect x="2" y="2" width="{tw-8}" height="{th-6}" rx="{(th-6)/2}" fill="{P["bg2"]}" '
                          f'stroke="{P["orange"]}" stroke-width="4"/>{teeth}'), d / "track.png")
    render(svg(16, th - 22, f'<rect width="16" height="{th-22}" fill="{P["orange"]}"/>'
                            f'<rect y="3" width="16" height="4" fill="{P["red"]}"/>'
                            f'<rect y="{th-30}" width="16" height="4" fill="#dc8726"/>'), d / "fill.png")
    # the hopper riding the zipper: her pfp in the silver pull ring (as on the telón's slider) —
    # the head cutout ends at her mouth, which looked cut off this small
    render(svg(136, 136, f'<circle cx="72" cy="73" r="62" fill="{INK}"/>' + asset("gigi/gigi-badge", 68, 68, 124)
                        + f'<circle cx="68" cy="68" r="61" fill="none" stroke="{P["silver"]}" stroke-width="7"/>'
                        + f'<circle cx="68" cy="68" r="65" fill="none" stroke="{INK}" stroke-width="2.6"/>'),
           d / "hopper.png", 84)
    # password prompt
    render(svg(760, 150, f'<rect x="14" y="16" width="740" height="128" rx="26" fill="{INK}"/>'
                         f'<rect x="4" y="4" width="740" height="128" rx="26" fill="{CREAM}" stroke="{P["orange"]}" stroke-width="8"/>'
                         f'<rect x="11" y="11" width="726" height="114" rx="20" fill="none" stroke="{P["red"]}" stroke-width="4"/>'
                         f'<text x="40" y="58" font-family="Gluten" font-weight="800" font-size="34" fill="{INK}">'
                         f'password, please? no peeking</text>'), d / "prompt.png")
    render(svg(40, 40, f'<circle cx="20" cy="20" r="14" fill="{P["rose"]}" stroke="{INK}" stroke-width="4"/>'), d / "bullet.png")
    (d / "gremurin.plymouth").write_text(
        "[Plymouth Theme]\nName=gremurin\nDescription=gremurin stickers sliding by while Gigi wakes up\n"
        "ModuleName=script\n\n[script]\nImageDir=/usr/share/plymouth/themes/gremurin\n"
        "ScriptFile=/usr/share/plymouth/themes/gremurin/gremurin.script\n")
    shutil.copy(BOOT / "plymouth/gremurin.script", d / "gremurin.script")
    # the «telón» (scripts/make-telon.py): the hood zipped shut, opening at boot, closed at shutdown
    from PIL import Image
    tel = ROOT / "config/quickshell/gremurin/telon"
    for f in ["top-flat", "bot-flat", "top-wedge", "bot-wedge", "slider", "xtape", "fang", "z"] + \
             [c.stem for c in tel.glob("cap-*.png")]:
        shutil.copy(tel / f"{f}.png", d / f"telon-{f}.png")
    peek = Image.open(tel / "gigi-peek.png")          # 640 px wide on a 1200 px tall screen
    peek.resize((640, round(peek.height * 640 / peek.width)), Image.LANCZOS).save(d / "telon-peek.png")
    return d


def build_splash():
    """picture systemd-stub shows from the UKI before plymouth starts (24-bit BMP, no alpha, drawn
    unscaled at the centre): the «telón» zipped shut with Gigi peeking — the same frame Plymouth opens
    with, so GRUB -> splash -> Plymouth doesn't jump. Sized for the 1920x1200 panel."""
    from PIL import Image
    tel = ROOT / "config/quickshell/gremurin/telon"
    W, H, half, ov = 1920, 1200, 600, 40
    im = Image.new("RGBA", (W, H), P["bg0"])
    top, bot = Image.open(tel / "top-flat.png"), Image.open(tel / "bot-flat.png")
    im.alpha_composite(bot.crop((0, 0, W, bot.height)), (0, half - ov))
    im.alpha_composite(top.crop((0, 0, W, top.height)), (0, 0))
    for name, x, y, sw, sh in (("xtape", W * 0.08, half * 0.22, 240, 160), ("fang", W * 0.86, half * 1.52, 150, 150)):
        st = Image.open(tel / f"{name}.png").resize((sw, sh), Image.LANCZOS)   # sizes as in Telon.qml
        im.alpha_composite(st, (int(x), int(y)))
    peek = Image.open(tel / "gigi-peek.png")
    peek = peek.resize((640, round(peek.height * 640 / peek.width)), Image.LANCZOS)
    im.alpha_composite(peek, ((W - 640) // 2, half + 14 - peek.height))
    im.convert("RGB").save(OUT / "splash.bmp")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    print(build_grub())
    print(build_plymouth())
    build_splash()
    shutil.rmtree(TMP)
