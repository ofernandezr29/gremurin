#!/usr/bin/env python3
"""gremurin GRUB menu generator, run by /etc/grub.d/09_gremurin during grub-mkconfig.

Finds what can be booted on the ESP and prints the GRUB menu entries:
  * every unified kernel image in EFI/Linux (title + kernel version read from the
    image's .osrel / .uname sections), chainloaded
  * other boot loaders on the same ESP (Windows, Ubuntu, Fedora, Debian, ...)
  * a USB stick through the firmware's BootNext, if the firmware lists one
  * UEFI firmware settings, restart, power off

With the gremurin theme on, each entry also gets an icon class gslotN and
icons/gslotN.png is drawn: the whole row of cards with entry N in the middle,
which is how the theme slides sideways.  If drawing fails the menu still comes
out and switches GRUB to the plain list theme.

environment (set by 09_gremurin):
  GREM_ESP         where the ESP is mounted (/boot, /efi, /boot/efi)
  GREM_ACCESS      file with the GRUB lines that select the ESP as root
  GREM_THEME_DIR   theme directory (only when GRUB_THEME is the gremurin theme)
  GREM_EFIBOOTMGR  (tests) file to read instead of running efibootmgr -v
"""
import os, pathlib, re, struct, subprocess, sys

ESP = pathlib.Path(os.environ.get("GREM_ESP", "/boot"))
ACCESS = pathlib.Path(os.environ["GREM_ACCESS"]).read_text() if os.environ.get("GREM_ACCESS") else ""
THEME = pathlib.Path(os.environ["GREM_THEME_DIR"]) if os.environ.get("GREM_THEME_DIR") else None

KNOWN = {  # ESP directory -> (kind, title)
    "ubuntu": ("ubuntu", "Ubuntu"), "fedora": ("fedora", "Fedora"), "debian": ("debian", "Debian"),
    "opensuse": ("linux", "openSUSE"), "pop": ("ubuntu", "Pop!_OS"), "neon": ("ubuntu", "KDE neon"),
    "linuxmint": ("ubuntu", "Linux Mint"), "manjaro": ("arch", "Manjaro"), "endeavouros": ("arch", "EndeavourOS"),
    "cachyos": ("arch", "CachyOS"), "garuda": ("arch", "Garuda"),
}
STD_CLASS = dict(arch="arch", windows="windows", ubuntu="ubuntu", fedora="fedora", debian="debian",
                 linux="gnu-linux", usb="usb", firmware="efi", reboot="restart", poweroff="shutdown")


def log(msg):
    print(f"gremurin: {msg}", file=sys.stderr)


def quote(s):
    return "'" + s.replace("'", "'\\''") + "'"


# ------------------------------------------------------------ discovery
def pe_sections(path, wanted=(".osrel", ".uname")):
    out = {}
    with open(path, "rb") as f:
        head = f.read(4096)
        if head[:2] != b"MZ":
            return out
        pe = struct.unpack_from("<I", head, 0x3C)[0]
        if head[pe:pe + 4] != b"PE\0\0":
            return out
        nsec, = struct.unpack_from("<H", head, pe + 6)
        optsz, = struct.unpack_from("<H", head, pe + 20)
        tab = pe + 24 + optsz
        if tab + nsec * 40 > len(head):
            f.seek(0); head = f.read(tab + nsec * 40)
        for i in range(nsec):
            o = tab + i * 40
            name = head[o:o + 8].rstrip(b"\0").decode("ascii", "replace")
            vsize, _va, rawsize, ptr = struct.unpack_from("<IIII", head, o + 8)
            if name in wanted:
                f.seek(ptr)
                out[name] = f.read(min(vsize or rawsize, rawsize, 1 << 16)).rstrip(b"\0").decode("utf-8", "replace")
    return out


def osrel(text):
    kv = {}
    for line in text.splitlines():
        m = re.match(r'^([A-Z_]+)=(.*)$', line.strip())
        if m:
            kv[m.group(1)] = m.group(2).strip().strip('"').strip("'")
    return kv


def kind_of(ident, like=""):
    for k in (ident, *like.split()):
        if k in ("arch", "ubuntu", "fedora", "debian"):
            return k
    return "linux"


def esp_path(p):
    return "/" + p.relative_to(ESP).as_posix()


def ukis():
    d = ESP / "EFI/Linux"
    files = sorted(d.glob("*.efi"), key=lambda p: ("fallback" in p.name, p.name)) if d.is_dir() else []
    out = []
    for f in files:
        try:
            sec = pe_sections(f)
        except OSError as e:
            log(f"skipping {f}: {e}"); continue
        rel = osrel(sec.get(".osrel", ""))
        fb = "fallback" in f.name
        title = rel.get("PRETTY_NAME") or rel.get("NAME") or f.stem
        uname = sec.get(".uname", "").strip()
        sub = ("fallback · " if fb else "") + (f"linux {uname}" if uname else f.name)
        out.append(dict(kind=kind_of(rel.get("ID", ""), rel.get("ID_LIKE", "")), fallback=fb,
                        title=title + (" (fallback)" if fb else ""), short="fallback" if fb else title, sub=sub,
                        body=f"chainloader {esp_path(f)}", id=f"gremurin-uki-{f.stem}"))
    return out


def loaders():
    out = []
    efi = ESP / "EFI"
    if not efi.is_dir():
        return out
    dirs = {p.name.lower(): p for p in efi.iterdir() if p.is_dir()}
    ms = dirs.get("microsoft")
    if ms:
        for c in ms.rglob("*"):
            if c.name.lower() == "bootmgfw.efi":
                out.append(dict(kind="windows", fallback=False, title="Windows", short="Windows",
                                sub="windows boot manager", body=f"chainloader {esp_path(c)}", id="gremurin-windows"))
                break
    for name, (kind, title) in KNOWN.items():
        p = dirs.get(name)
        if not p:
            continue
        files = {c.name.lower(): c for c in p.iterdir() if c.is_file()}
        for want in ("shimx64.efi", "grubx64.efi", "systemd-bootx64.efi"):
            if want in files:
                out.append(dict(kind=kind, fallback=False, title=title, short=title,
                                sub=f"its own {want.split('x64')[0]}", body=f"chainloader {esp_path(files[want])}",
                                id=f"gremurin-{name}"))
                break
    return out


def usb():
    src = os.environ.get("GREM_EFIBOOTMGR")
    try:
        text = pathlib.Path(src).read_text() if src else subprocess.run(
            ["efibootmgr"], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return []
    for line in text.splitlines():
        m = re.match(r"^Boot([0-9A-Fa-f]{4})\*?\s+(.*?)(\t|$)", line)
        if m and "usb" in m.group(2).lower():
            return [dict(kind="usb", fallback=False, title="USB stick", short="USB stick",
                         sub="boot it once", id="gremurin-usb",
                         body=f"if bootnext {m.group(1)}; then\n    reboot\n  fi")]
    return []


def extras():
    return [dict(kind="firmware", fallback=False, title="Firmware settings", short="firmware",
                 sub="UEFI · poke the BIOS", body="fwsetup", id="gremurin-firmware"),
            dict(kind="reboot", fallback=False, title="Restart", short="restart",
                 sub="again! again!", body="reboot", id="gremurin-reboot"),
            dict(kind="poweroff", fallback=False, title="Power off", short="power off",
                 sub="eepy time", body="halt", id="gremurin-poweroff")]


# ------------------------------------------------------------ strips
def draw_strips(entries, theme):
    import json
    from PIL import Image, ImageDraw, ImageFont
    cards = theme / "cards"
    meta = json.loads((cards / "meta.json").read_text())
    W, H, cy = meta["width"], meta["height"], meta["centre_y"]
    col = meta["colors"]
    fonts = {}

    def font(name, size):
        key = (name, size)
        if key not in fonts:
            fonts[key] = ImageFont.truetype(str(cards / name), size)
        return fonts[key]

    def fit_text(draw, text, spec, x):
        size = spec["size"]
        while size > 14:
            f = font(spec["font"], size)
            if draw.textlength(text, font=f) <= spec["maxw"]:
                break
            size -= 2
        draw.text((x, spec["y"]), text, font=f, fill=spec["color"], anchor="ms")

    def card(e, sel):
        g = meta["sel" if sel else "side"]
        tag = e["kind"] + ("-fallback" if e["fallback"] else "")
        im = Image.open(cards / f"{tag}-{'sel' if sel else 'side'}.png").convert("RGBA")
        d = ImageDraw.Draw(im)
        x, y, w, h = g["card"]
        fit_text(d, e["short"] if not sel else e["title"].replace(" (fallback)", ""), g["title"], x + w / 2)
        if sel and g.get("sub"):
            fit_text(d, e["sub"], g["sub"], x + w / 2)
        return im, x + w / 2, y + h / 2

    def put(dst, im, x, y, alpha=1.0):
        if alpha < 1:
            a = im.getchannel("A").point(lambda v: int(v * alpha))
            im = im.copy(); im.putalpha(a)
        x, y = int(round(x)), int(round(y))
        l, t = max(0, -x), max(0, -y)
        r, b = min(im.width, W - x), min(im.height, H - y)
        if r <= l or b <= t:
            return
        dst.alpha_composite(im.crop((l, t, r, b)), (x + l, y + t))

    sel_cards = [card(e, True) for e in entries]
    side_cards = [card(e, False) for e in entries]
    n = len(entries)
    for old in (theme / "icons").glob("gslot*.png"):
        old.unlink()
    for i in range(n):
        strip = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for j in range(n):
            dj = j - i
            if dj == 0 or abs(dj) > 2:
                continue
            im, ccx, ccy = side_cards[j]
            off = meta["step1"] if abs(dj) == 1 else meta["step2"]
            put(strip, im, W / 2 + (off if dj > 0 else -off) - ccx, cy - ccy, 1.0 if abs(dj) == 1 else 0.45)
        im, ccx, ccy = sel_cards[i]
        put(strip, im, W / 2 - ccx, cy - ccy)
        # position dots, drawn 4x and scaled down for smooth edges
        q = 4
        gap, r = 30, 7
        pill = 22
        tot = (n - 1) * gap + 2 * pill
        dots = Image.new("RGBA", (int(tot + 2 * r + 8) * q, 24 * q), (0, 0, 0, 0))
        dd = ImageDraw.Draw(dots)
        xx = 4 + r
        for j in range(n):
            if j == i:
                dd.rounded_rectangle(((xx - r) * q, 5 * q, (xx + 2 * pill - r) * q, 19 * q), radius=7 * q,
                                     fill=col["orange"], outline=col["cream"], width=2 * q)
                xx += 2 * pill + gap - 2 * r
            else:
                dd.ellipse(((xx - r) * q, (12 - r) * q, (xx + r) * q, (12 + r) * q), fill=col["hair"])
                xx += gap
        dots = dots.resize((dots.width // q, dots.height // q), Image.LANCZOS)
        put(strip, dots, (W - dots.width) / 2, meta["dots_y"] - 12)
        strip.save(theme / "icons" / f"gslot{i}.png", optimize=False, compress_level=6)


# ------------------------------------------------------------ output
def main():
    entries = ukis() + loaders() + usb() + extras()
    if not any(e["body"].startswith("chainloader") for e in entries):
        log("no kernel image found on the ESP"); sys.exit(1)
    strips = False
    if THEME:
        try:
            draw_strips(entries, THEME)
            strips = True
        except Exception as e:  # noqa: BLE001 -- never break the menu over a picture
            log(f"could not draw the carousel ({e}); using the plain list")
            for old in (THEME / "icons").glob("gslot*.png"):
                try: old.unlink()
                except OSError: pass
    out = ["# gremurin: entries + carousel icons made by gremurin-menu.py"]
    if THEME and not strips:
        out += ["insmod regexp",
                "if regexp --set=1:gremdir '^(.*)/theme\\.txt$' \"$theme\"; then set theme=\"$gremdir/plain.txt\"; fi"]
    for i, e in enumerate(entries):
        tag = e["kind"] + ("-fallback" if e["fallback"] else "")
        classes = (f"--class gslot{i} " if strips else "") + f"--class g{tag} --class {STD_CLASS[e['kind']]}"
        access = ACCESS.strip().replace("\n", "\n  ") if e["body"].startswith(("chainloader", "if bootnext")) else ""
        body = (f"  {access}\n" if access else "") + "  " + e["body"]
        if e["kind"] == "linux" or e["body"].startswith("chainloader"):
            body = "  insmod chain\n" + body
        out.append(f"menuentry {quote(e['title'])} {classes} --id {e['id']} {{\n{body}\n}}")
        log(f"{i}: {e['title']}  [{e['sub']}]")
    print("\n".join(out))


if __name__ == "__main__":
    main()
