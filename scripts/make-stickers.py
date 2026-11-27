#!/usr/bin/env python3
"""Grem sticker pack for chats (GremStickers BetterDiscord plugin, or anywhere else).

Reuses the grem drawing from make-grem.py and adds faces (happy, cry, angry, shock, love) and
Gluten captions. Writes assets/stickers/*.svg + 320 px PNGs; install.sh copies the PNGs to
~/Imágenes/Stickers/Grem (XDG pictures dir).
"""
import importlib.util
import pathlib
import subprocess

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("grem", HERE / "make-grem.py")
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)

OUT = G.ROOT / "assets" / "stickers"
INK, RIM, CHEEK, TONGUE = G.INK, G.RIM, G.CHEEK, G.TONGUE
ORANGE, YELLOW, ROSE, BLUE = "#fb9a2c", "#ffcf3f", "#ff4f6d", "#8fd0ff"


def cheeks(op=".7"):
    return (f'<ellipse cx="42" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity="{op}"/>'
            f'<ellipse cx="160" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity="{op}"/>')


def w_mouth(y=80, tongue=False):
    t = ""
    if tongue:
        t = (f'<path d="M90 {y+10} C90 {y+40} 93 {y+56} 102 {y+56} C111 {y+56} 114 {y+40} 114 {y+10} Z" '
             f'fill="{TONGUE}" stroke="{INK}" stroke-width="4.5" stroke-linejoin="round"/>')
    return t + (f'<path d="M84 {y} C84 {y+13} 97 {y+15} 102 {y+6} C107 {y+15} 120 {y+13} 120 {y}" fill="none" '
                f'stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')


def face_happy():
    arc = lambda x: (f'<path d="M{x-12} 70 C{x-8} 56 {x+8} 56 {x+12} 70" fill="none" stroke="{INK}" '
                     f'stroke-width="6" stroke-linecap="round"/>')
    return arc(64) + arc(136) + cheeks(".9") + (
        f'<path d="M84 84 C86 112 118 112 120 84 Z" fill="{TONGUE}" stroke="{INK}" stroke-width="4.5" '
        f'stroke-linejoin="round"/>')


def face_cry():
    tear = lambda x: (f'<path d="M{x} 74 C{x-9} 92 {x-7} 104 {x} 104 C{x+7} 104 {x+9} 92 {x} 74 Z" fill="{BLUE}" '
                      f'stroke="{INK}" stroke-width="3"/>')
    eye = lambda x: (f'<path d="M{x-11} 66 C{x-5} 58 {x+5} 58 {x+11} 66" fill="none" stroke="{INK}" '
                     f'stroke-width="6" stroke-linecap="round"/>')
    return (eye(64) + eye(136) + cheeks(".5") + tear(56) + tear(146)
            + f'<path d="M88 100 C94 90 110 90 116 100" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>')


def face_angry():
    return (f'<path d="M48 50 L78 62" stroke="{INK}" stroke-width="6.5" stroke-linecap="round"/>'
            f'<path d="M152 50 L122 62" stroke="{INK}" stroke-width="6.5" stroke-linecap="round"/>'
            f'<circle cx="66" cy="72" r="7" fill="{INK}"/><circle cx="134" cy="72" r="7" fill="{INK}"/>'
            + cheeks(".95")
            + f'<path d="M86 100 L94 92 L102 100 L110 92 L118 100" fill="none" stroke="{INK}" stroke-width="5" '
              f'stroke-linecap="round" stroke-linejoin="round"/>'
            # anger mark
            + f'<g transform="translate(160 28)" stroke="{ROSE}" stroke-width="5" stroke-linecap="round" fill="none">'
              f'<path d="M-10 -2 C-4 -2 -2 -4 -2 -10"/><path d="M10 -2 C4 -2 2 -4 2 -10"/>'
              f'<path d="M-10 2 C-4 2 -2 4 -2 10"/><path d="M10 2 C4 2 2 4 2 10"/></g>')


def face_shock():
    return (f'<circle cx="64" cy="66" r="11" fill="#fff" stroke="{INK}" stroke-width="4"/>'
            f'<circle cx="64" cy="66" r="4.5" fill="{INK}"/>'
            f'<circle cx="136" cy="66" r="11" fill="#fff" stroke="{INK}" stroke-width="4"/>'
            f'<circle cx="136" cy="66" r="4.5" fill="{INK}"/>'
            + cheeks(".5")
            + f'<ellipse cx="102" cy="100" rx="11" ry="14" fill="{TONGUE}" stroke="{INK}" stroke-width="4.5"/>')


def face_love():
    heart = lambda x, y, s=1: (f'<path transform="translate({x} {y}) scale({s})" d="M0 8 C-14 -2 -12 -14 -4 -14 '
                               f'C0 -14 0 -10 0 -9 C0 -10 0 -14 4 -14 C12 -14 14 -2 0 8 Z" fill="{ROSE}" '
                               f'stroke="{INK}" stroke-width="2.6" stroke-linejoin="round"/>')
    return heart(64, 70, 1.25) + heart(136, 70, 1.25) + cheeks(".9") + w_mouth(84)


def face_smug():
    return (f'<path d="M50 66 L78 66" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
            f'<path d="M122 66 L150 66" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
            f'<circle cx="70" cy="70" r="4" fill="{INK}"/><circle cx="142" cy="70" r="4" fill="{INK}"/>'
            + cheeks(".7") + w_mouth(84))


def caption(text, y, size=40, fill=YELLOW, x=100, rot=-4):
    return (f'<text x="{x}" y="{y}" text-anchor="middle" transform="rotate({rot} {x} {y})" font-family="Gluten" '
            f'font-weight="900" font-size="{size}" fill="{fill}" stroke="{INK}" stroke-width="7" '
            f'stroke-linejoin="round" paint-order="stroke">{text}</text>')


def bubble(text, x=150, y=20, size=26):
    w = 18 + size * 0.62 * len(text)
    return (f'<g transform="translate({x} {y})">'
            f'<path d="M{-w/2} -22 H{w/2} Q{w/2+10} -22 {w/2+10} -12 V10 Q{w/2+10} 20 {w/2} 20 H8 L-6 34 L-4 20 '
            f'H{-w/2} Q{-w/2-10} 20 {-w/2-10} 10 V-12 Q{-w/2-10} -22 {-w/2} -22 Z" fill="{RIM}" stroke="{INK}" '
            f'stroke-width="4" stroke-linejoin="round"/>'
            f'<text x="0" y="{size*0.35}" text-anchor="middle" font-family="Gluten" font-weight="900" '
            f'font-size="{size}" fill="{INK}">{text}</text></g>')


def zz():
    return (f'<text x="166" y="30" font-family="Gluten" font-weight="900" font-size="28" fill="{RIM}" stroke="{INK}" '
            f'stroke-width="2" paint-order="stroke">z</text>'
            f'<text x="186" y="10" font-family="Gluten" font-weight="900" font-size="20" fill="{RIM}" stroke="{INK}" '
            f'stroke-width="2" paint-order="stroke">z</text>')


def sparkles():
    star = lambda x, y, s: (f'<path transform="translate({x} {y}) scale({s})" d="M0 -12 C2 -3 3 -2 12 0 C3 2 2 3 0 12 '
                            f'C-2 3 -3 2 -12 0 C-3 -2 -2 -3 0 -12 Z" fill="{YELLOW}" stroke="{INK}" stroke-width="2.4"/>')
    return star(-2, 30, 1.2) + star(196, 40, 1) + star(178, 2, .8)


FRONT = G.front
VB = "-34 -44 274 254"     # room for captions under and bubbles over the grem
STICKERS = {
    "grem": FRONT(G.face_awake()),
    "grem-hola": FRONT(G.face_awake()) + bubble("hola!"),
    "grem-grem": FRONT(G.face_awake()) + caption("GREM!", 196, 50),
    "grem-jaja": FRONT(face_happy()) + caption("jajaja", 196, 44),
    "grem-love": FRONT(face_love()) + bubble("♥", 158, 16, 30),
    "grem-cry": FRONT(face_cry()) + caption("buaa", 196, 44, BLUE),
    "grem-grr": FRONT(face_angry()) + caption("grrr", 196, 46, ROSE),
    "grem-que": FRONT(face_shock()) + bubble("¿¡?!", 152, 16),
    "grem-mimir": FRONT(G.face_eepy()) + zz() + caption("a mimir", 196, 40, "#cfe6ff"),
    "grem-eepy": FRONT(G.face_eepy()) + zz(),
    "grem-gracias": FRONT(face_happy()) + sparkles() + caption("gracias!", 196, 38, ORANGE),
    "grem-gg": FRONT(face_smug()) + caption("GG", 196, 56, ORANGE, rot=-8),
    "grem-ok": FRONT(face_smug()) + bubble("ok", 158, 18),
    "grem-w": FRONT(G.face_awake()) + caption("wwww", 196, 44),
    "grem-hambre": FRONT(G.face_awake()) + bubble("hambre", 140, 14, 22),
    "grem-peek": FRONT(G.face_awake()),
}
VIEWBOX = {"grem": "-16 8 232 158", "grem-eepy": "-16 -12 232 178", "grem-peek": "0 10 200 90"}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, inner in STICKERS.items():
        p = OUT / f"{name}.svg"
        p.write_text(G.svg(inner, VIEWBOX.get(name, VB)))
        subprocess.run(["rsvg-convert", "-w", "320", str(p), "-o", str(OUT / f"{name}.png")], check=True)
        print(p.with_suffix(".png"))


if __name__ == "__main__":
    main()
