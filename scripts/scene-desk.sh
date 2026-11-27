#!/bin/sh
# preview scene 1 (used by the screenshot session)
P=$(dirname "$0")/preview-nested.sh
R=${XDG_RUNTIME_DIR}/gremurin-preview
REPO=$(cd "$(dirname "$0")/.." && pwd)
for a in $($P ctl clients -j | python3 -c 'import json,sys;print(" ".join(c["address"] for c in json.load(sys.stdin)))'); do
    $P hypr "hl.dispatch(hl.dsp.window.close({ window = \"address:$a\" }))" >/dev/null
done
sleep 1
$P run "kitty $R/ff.sh"; sleep 0.7
$P run "kitty nvim --clean -c 'colorscheme vim' -c 'set notermguicolors number cursorline' -c 'syntax on' $REPO/config/hypr/gremurin/look.lua"; sleep 0.7
$P run "kitty tty-clock -c -C 3 -b"; sleep 4
