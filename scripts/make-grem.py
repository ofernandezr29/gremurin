#!/usr/bin/env python3
"""Draws the Grem — Gigi Murin's fan mascot — as fresh vector art.

Reference: the official 1st-anniversary grem plushie (Geek Jack shop photo).
  front: a yellow dome, white lower half, flat white flipper paws sticking out
         at the bottom, one dot eye + one X eye, orange cheeks, a "w" mouth with
         a long salmon tongue.

Writes assets/grem.svg (front), grem-eepy.svg (front, asleep),
grem-peek.svg (top of the head) + PNGs.
"""
import pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets"
INK = "#2b211c"
YEL_HI, YEL, YEL_LO = "#ffd877", "#f6c35a", "#e6a93e"
WHITE = "#fffdf8"
CHEEK = "#f2a24a"
TONGUE = "#ef7867"
RIM = "#fff4e6"

DEFS = f"""<defs>
  <radialGradient id="gbody" cx="42%" cy="25%" r="85%">
    <stop offset="0" stop-color="{YEL_HI}"/><stop offset=".6" stop-color="{YEL}"/><stop offset="1" stop-color="{YEL_LO}"/>
  </radialGradient>
  <filter id="sticker" x="-10%" y="-10%" width="120%" height="120%">
    <feMorphology in="SourceAlpha" operator="dilate" radius="5" result="d"/>
    <feFlood flood-color="{RIM}"/><feComposite in2="d" operator="in" result="rim"/>
    <feMerge><feMergeNode in="rim"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <clipPath id="fclip"><path d="{{FRONT}}"/></clipPath>
</defs>"""

# ---------------- front ----------------
# dome: round top, wide flat-ish bottom (200 x 150 box)
FRONT = ("M100 18 C152 18 184 56 188 100 C191 132 178 150 150 152 L50 152 "
         "C22 150 9 132 12 100 C16 56 48 18 100 18 Z")


def paws_front():
    # flat white flippers sticking out sideways at the bottom
    return (f'<rect x="-8" y="132" width="44" height="18" rx="9" fill="{WHITE}" stroke="{INK}" stroke-width="3.5"/>'
            f'<rect x="164" y="132" width="44" height="18" rx="9" fill="{WHITE}" stroke="{INK}" stroke-width="3.5"/>')


def front(face):
    return (paws_front()
            + f'<path d="{FRONT}" fill="url(#gbody)"/>'
            # white lower half, gently curved
            + f'<g clip-path="url(#fclip)"><path d="M0 100 C50 92 150 92 200 100 L200 160 L0 160 Z" fill="{WHITE}"/></g>'
            + f'<path d="{FRONT}" fill="none" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
            + f'<path d="M60 38 C72 30 86 27 98 27" fill="none" stroke="#fff6cf" stroke-width="5" stroke-linecap="round" opacity=".8"/>'
            + face)


def face_awake():
    return (
        f'<circle cx="64" cy="64" r="8" fill="{INK}"/>'
        f'<circle cx="61.5" cy="61.5" r="2.4" fill="#fff"/>'
        f'<path d="M124 54 L146 76 M146 54 L124 76" stroke="{INK}" stroke-width="6.5" stroke-linecap="round"/>'
        f'<ellipse cx="42" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity=".7"/>'
        f'<ellipse cx="160" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity=".7"/>'
        # small cat "w" mouth, tongue hanging out from under it
        f'<path d="M90 90 C90 120 93 136 102 136 C111 136 114 120 114 90 Z" fill="{TONGUE}" stroke="{INK}" stroke-width="4.5" stroke-linejoin="round"/>'
        f'<path d="M102 102 L102 122" stroke="#c9564a" stroke-width="3" stroke-linecap="round"/>'
        f'<path d="M84 80 C84 93 97 95 102 86 C107 95 120 93 120 80" fill="none" stroke="{INK}" '
        f'stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')


def face_eepy():
    return (
        f'<path d="M54 66 C60 72 70 72 76 66" fill="none" stroke="{INK}" stroke-width="5.5" stroke-linecap="round"/>'
        f'<path d="M124 66 C130 72 140 72 146 66" fill="none" stroke="{INK}" stroke-width="5.5" stroke-linecap="round"/>'
        f'<ellipse cx="42" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity=".7"/>'
        f'<ellipse cx="160" cy="84" rx="13" ry="10" fill="{CHEEK}" opacity=".7"/>'
        f'<path d="M88 82 C88 92 98 94 102 87 C106 94 116 92 116 82" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
        f'<circle cx="128" cy="104" r="10" fill="#d6ecff" opacity=".85" stroke="{INK}" stroke-width="2"/>'
        f'<circle cx="125" cy="101" r="2.5" fill="#fff"/>')


def svg(inner, vb, sticker=True):
    g = f'<g filter="url(#sticker)">{inner}</g>' if sticker else inner
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}">'
            + DEFS.replace("{FRONT}", FRONT) + g + "</svg>")


def write(name, content, w):
    p = OUT / f"{name}.svg"
    p.write_text(content)
    subprocess.run(["rsvg-convert", "-w", str(w), str(p), "-o", str(OUT / f"{name}.png")], check=True)
    print(p)


if __name__ == "__main__":
    write("grem", svg(front(face_awake()), "-16 8 232 158"), 512)
    zz = (f'<text x="166" y="30" font-family="Gluten" font-weight="900" font-size="28" fill="{RIM}" stroke="{INK}" '
          f'stroke-width="2" paint-order="stroke">z</text>'
          f'<text x="186" y="10" font-family="Gluten" font-weight="900" font-size="20" fill="{RIM}" stroke="{INK}" '
          f'stroke-width="2" paint-order="stroke">z</text>')
    write("grem-eepy", svg(front(face_eepy()) + zz, "-16 -12 232 178"), 512)
    write("grem-peek", svg(front(face_awake()), "0 10 200 90"), 512)
