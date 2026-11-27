#!/usr/bin/env python3
"""gremurin «telón»: Gigi's hood zipping shut over the whole screen, and unzipping open.

One look shared by the session intro/outro (Quickshell), the SDDM login and the
Plymouth boot / shutdown animation.  The screen is split in two orange halves that
meet at the middle with a silver zipper chain.  The slider runs along the seam:
left of it the halves are zipped together, right of it they spread apart in a V.

Every picture is drawn for a 1200 px tall screen (half = 600) and scaled by the
users by screen height:
  top-flat.png / bot-flat.png    the zipped part, 4000 px wide; shown clipped to [0, slider x]
  top-wedge.png / bot-wedge.png  the opening: LEAD px of zipped fabric, then the diagonal edge
                                 rising to the screen edge over WEDGE px; its x = slider - LEAD
  slider.png                     the zipper slider with Gigi's head as the pull, centre = (slider, seam)
  geometry in telon.json

  python3 scripts/make-telon.py   -> config/quickshell/gremurin/telon/
"""
import importlib.util, json, math, pathlib, shutil

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("bootb", ROOT / "boot/build.py")
B = importlib.util.module_from_spec(spec); spec.loader.exec_module(B)
P, INK, CREAM, svg, render, asset = B.P, B.INK, B.CREAM, B.svg, B.render, B.asset

OUT = ROOT / "config/quickshell/gremurin/telon"
HALF = 600          # half screen
OV = 40             # overhang past the seam (teeth + shadow)
FW = 4000           # flat strip width
WEDGE = 900         # horizontal run of the opening (slope 600/900)
LEAD = 60           # zipped fabric at the wedge's left end (covers the clip seam)
PITCH = 16          # zipper teeth
TAPE = 15
ORANGE, ORANGE_D = P["orange"], "#dc8726"


def teeth_along(pts, phase, out_sign):
    """silver teeth every PITCH px along the polyline, straddling the edge a bit outward"""
    o, carry = [], phase
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        if L == 0: continue
        ux, uy = (x1 - x0) / L, (y1 - y0) / L
        ang = math.degrees(math.atan2(uy, ux))
        d = carry
        while d < L:
            cx, cy = x0 + ux * d, y0 + uy * d
            o.append(f'<g transform="translate({cx:.1f},{cy:.1f}) rotate({ang:.2f})">'
                     f'<rect x="-4.6" y="{-9 if out_sign < 0 else -3}" width="9.2" height="12" rx="2" '
                     f'fill="{P["silver"]}" stroke="{INK}" stroke-width="1.6"/>'
                     f'<rect x="-2.6" y="{-7 if out_sign < 0 else -1}" width="2.4" height="8" fill="#fff" opacity=".45"/></g>')
            d += PITCH
        carry = d - L
    return "".join(o)


def half(W, edge, phase, bottom, uid):
    """one half as an svg body. `edge` = polyline of the free edge (in top-half coords:
    fabric is above it). bottom halves are drawn the same way and flipped."""
    poly = [(-10, -10), (W + 10, -10)] + [(x, y) for x, y in reversed(edge)]
    pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in poly)
    epath = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in edge)
    fabric = ORANGE_D if bottom else ORANGE
    o = [f'<defs><clipPath id="c{uid}"><polygon points="{pts}"/></clipPath></defs>',
         # hard ink shadow of the edge, then the fabric
         f'<polygon points="{pts}" fill="{INK}" opacity=".85" transform="translate(0,7)"/>',
         f'<polygon points="{pts}" fill="{fabric}"/>',
         # a little depth: darker towards the seam, and the faint weave of the fabric (period = PITCH,
         # so a strip moved by whole teeth looks still)
         f'<defs><linearGradient id="g{uid}" x1="0" y1="0" x2="0" y2="{HALF}" gradientUnits="userSpaceOnUse">'
         f'<stop offset="0" stop-color="#fff" stop-opacity=".06"/><stop offset=".7" stop-color="#000" stop-opacity="0"/>'
         f'<stop offset="1" stop-color="#000" stop-opacity=".16"/></linearGradient>'
         f'<pattern id="w{uid}" width="{PITCH}" height="{PITCH}" patternUnits="userSpaceOnUse">'
         f'<circle cx="8" cy="8" r="1.5" fill="{INK}" opacity=".10"/></pattern></defs>'
         f'<polygon points="{pts}" fill="url(#g{uid})"/><polygon points="{pts}" fill="url(#w{uid})"/>',
         # stitch line running parallel to the edge
         f'<g clip-path="url(#c{uid})"><path d="{epath}" fill="none" stroke="{INK}" stroke-opacity=".35" stroke-width="{2*(TAPE+22)}"/>'
         f'<path d="{epath}" fill="none" stroke="{fabric}" stroke-width="{2*(TAPE+20)}"/>'
         f'<path d="{epath}" fill="none" stroke="{INK}" stroke-width="{2*TAPE+3}"/>'
         f'<path d="{epath}" fill="none" stroke="{P["bg2"]}" stroke-width="{2*TAPE}"/></g>',
         f'<path d="{epath}" fill="none" stroke="{INK}" stroke-width="2.4"/>']
    if not bottom:
        # the red lining showing along the top edge of the screen
        o.append(f'<rect x="-10" y="0" width="{W + 20}" height="7" fill="{P["red"]}"/>')
    o.append(teeth_along(edge, phase, +1))
    return "".join(o)


def flip(body, W, H):
    return f'<g transform="translate(0,{H}) scale(1,-1)">{body}</g>'


CAPTIONS = {"hola": "gi murin!", "wake": "waking Gigi up", "bye": "bye bye!", "brb": "brb!",
            "nap": "nap time, see you", "out": "see ya, gremlin"}


def main():
    OUT.mkdir(parents=True, exist_ok=True)   # Telon.qml lives here too: only the pictures are redone
    for f in list(OUT.glob("*.png")) + list(OUT.glob("*.json")): f.unlink()
    H = HALF + OV
    flat_edge = [(-10, HALF), (FW + 10, HALF)]
    ww = LEAD + WEDGE + 40
    wedge_edge = [(-10, HALF), (LEAD, HALF), (LEAD + WEDGE, 0), (LEAD + WEDGE + 40, -60)]
    # wedge strips start at slider - LEAD; flat strips at 0 (clipped). keep the teeth phase
    # continuous at the slider only roughly — the slider covers the join.
    for name, W, edge in (("flat", FW, flat_edge), ("wedge", ww, wedge_edge)):
        render(svg(W, H, half(W, edge, 4, False, "t" + name)), OUT / f"top-{name}.png")
        render(svg(W, H, flip(half(W, edge, 12, True, "b" + name), W, H)), OUT / f"bot-{name}.png")

    # the slider: a silver body sitting on the seam, Gigi's head hanging as the pull tab
    sw, sh = 150, 230
    cx, cy = 75, 40
    body = (f'<rect x="{cx-38+4}" y="{cy-26+5}" width="76" height="52" rx="14" fill="{INK}"/>'
            f'<rect x="{cx-38}" y="{cy-26}" width="76" height="52" rx="14" fill="{P["silver"]}" stroke="{INK}" stroke-width="3"/>'
            f'<rect x="{cx-30}" y="{cy-19}" width="60" height="9" rx="4" fill="#fff" opacity=".5"/>'
            f'<rect x="{cx-9}" y="{cy+14}" width="18" height="40" rx="9" fill="{P["silver"]}" stroke="{INK}" stroke-width="3"/>'
            f'<circle cx="{cx+4}" cy="{cy+112+5}" r="58" fill="{INK}"/>'
            + asset("gigi/gigi-badge", cx, cy + 112, 120)
            + f'<circle cx="{cx}" cy="{cy+112}" r="58" fill="none" stroke="{P["silver"]}" stroke-width="6"/>'
            f'<circle cx="{cx}" cy="{cy+112}" r="61" fill="none" stroke="{INK}" stroke-width="2.4"/>')
    render(svg(sw, sh, body), OUT / "slider.png")

    (OUT / "telon.json").write_text(json.dumps(dict(half=HALF, overhang=OV, flat=FW, wedge=WEDGE, lead=LEAD,
                                                    pitch=PITCH, slider=[sw, sh, cx, cy]), indent=1))
    shutil.copy(ROOT / "assets/gigi/gigi-peek.png", OUT / "gigi-peek.png")
    # stickers on the closed hood
    render(svg(120, 80, B.xtape(60, 38, 1.9, -8)), OUT / "xtape.png")
    render(svg(90, 90, B.fang_tag(42, 42, 2.6, 10)), OUT / "fang.png")
    render(svg(70, 80, f'<text x="38" y="66" text-anchor="middle" font-family="Gluten" font-weight="900" font-size="64" '
                       f'fill="{CREAM}" stroke="{INK}" stroke-width="6" paint-order="stroke">z</text>'), OUT / "z.png")
    # captions for Plymouth (it has no Gluten): cream, ink outline + hard shadow
    for key, text in CAPTIONS.items():
        w = 80 + 44 * len(text)
        render(svg(w, 120, f'<text x="{w/2+6}" y="92" text-anchor="middle" font-family="Gluten" font-weight="900" '
                           f'font-size="68" fill="{INK}">{text}</text>'
                           f'<text x="{w/2}" y="86" text-anchor="middle" font-family="Gluten" font-weight="900" '
                           f'font-size="68" fill="{CREAM}" stroke="{INK}" stroke-width="7" paint-order="stroke">{text}</text>'),
               OUT / f"cap-{key}.png")
    print(OUT)


if __name__ == "__main__":
    try:
        main()
    finally:
        shutil.rmtree(B.TMP, ignore_errors=True)
