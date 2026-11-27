#!/usr/bin/env python3
"""One-off palette move (2026-11-25): from the chocolate «grem» palette to
Gigi's real design — charcoal jacket, hood orange, red lining, blonde/brown hair.
usage: remap-palette.py FILES..."""
import re, sys
MAP = {
    "140d0a": "121315", "241812": "1c1d21", "33231a": "2a2b31", "6b4430": "5a3a28",
    "c99a6e": "e3c28c", "fff0df": "fff4e6", "b89c86": "a8a4a6", "0f0b09": "0d0d10",
    "ff8c1a": "fb9a2c", "ffb15c": "ffc06a", "ffd447": "ffcf3f", "f0386b": "ff4f6d",
    "e47d17": "e0831c",
}
pat = re.compile("#(" + "|".join(MAP) + ")", re.I)
for f in sys.argv[1:]:
    s = open(f, encoding="utf-8").read()
    n = pat.sub(lambda m: "#" + MAP[m.group(1).lower()], s)
    # bare hex (lua palette, ini files) too
    n = re.sub(r'(?<![0-9a-fA-F#])(' + "|".join(MAP) + r')(?![0-9a-fA-F])', lambda m: MAP[m.group(1).lower()], n, flags=re.I)
    if n != s:
        open(f, "w", encoding="utf-8").write(n); print("remapped", f)
