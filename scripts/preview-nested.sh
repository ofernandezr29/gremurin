#!/usr/bin/env bash
# Real screenshots without touching your desktop:
# runs a second Hyprland *inside* the current one, with the repo linked into a
# throw-away XDG_CONFIG_HOME, renders onto a headless 1920x1200@1.5 output and
# grabs it with grim. The nested window is parked in a hidden special
# workspace of the host (rule added at runtime, removed at the end).
#
#   scripts/preview-nested.sh start           boot the nested session
#   scripts/preview-nested.sh run CMD...      run a command inside it
#   scripts/preview-nested.sh shot OUT.png    screenshot
#   scripts/preview-nested.sh hypr LUA        hyprctl eval inside it
#   scripts/preview-nested.sh stop
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
RUN=${GREM_PREVIEW_DIR:-${XDG_RUNTIME_DIR}/gremurin-preview}
FAKE=$RUN/config
mkdir -p "$RUN"

inst() { cat "$RUN/instance" 2>/dev/null; }
wl()   { cat "$RUN/wayland" 2>/dev/null; }
# NEVER let an empty instance through: `hyprctl -i ""` talks to the LIVE Hyprland (that once
# unloaded the live orejas plugin and crashed the user's session)
nh() {
    local i; i=$(inst)
    if [ -z "$i" ] || ! hyprctl instances -j | grep -q "\"$i\""; then
        echo "preview-nested: no nested session running (refusing to talk to the live Hyprland)" >&2; return 1
    fi
    hyprctl -i "$i" "$@"
}

case "${1:-}" in
start)
    rm -rf "$FAKE"; mkdir -p "$FAKE"
    XDG_CONFIG_HOME=$FAKE "$REPO/install.sh" --link >/dev/null
    cat > "$FAKE/hypr/preview.lua" <<EOF
GREM_PREVIEW = true
dofile("$FAKE/hypr/hyprland.lua")
hl.config({ xwayland = { enabled = false }, misc = { disable_autoreload = true } })
EOF
    # host: hide the nested compositor's window, never focus it
    hyprctl eval 'GREM_PREVIEW_RULE = hl.window_rule({ name = "grem-preview-hide", match = { class = "^aquamarine$" }, workspace = "special:grempreview silent", no_initial_focus = true })' >/dev/null
    before=$(hyprctl instances -j | python3 -c 'import json,sys;print(" ".join(i["instance"] for i in json.load(sys.stdin)))')
    # a copy of the repo's plugin build (never unload/swap plugins at runtime: see plugin/orejas/main.cpp)
    [ -f "$REPO/plugin/orejas/orejas.so" ] && cp "$REPO/plugin/orejas/orejas.so" "$RUN/orejas.so"
    env XDG_CONFIG_HOME="$FAKE" GREMURIN_NO_NOTIFS=1 GREMURIN_OREJAS="${GREM_PREVIEW_OREJAS:-$RUN/orejas.so}" \
        HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_CRASHREPORTER=1 \
        setsid Hyprland -c "$FAKE/hypr/preview.lua" >"$RUN/hyprland.log" 2>&1 &
    echo $! > "$RUN/pid"
    for _ in $(seq 50); do
        sleep 0.2
        new=$(hyprctl instances -j | python3 -c '
import json,sys
before=set(sys.argv[1].split())
for i in json.load(sys.stdin):
    if i["instance"] not in before: print(i["instance"], i["wl_socket"]); break' "$before")
        [ -n "$new" ] && break
    done
    [ -n "$new" ] || { echo "nested Hyprland did not start, see $RUN/hyprland.log"; exit 1; }
    echo "${new% *}" > "$RUN/instance"; echo "${new#* }" > "$RUN/wayland"
    sleep 1
    nh output create headless GREMSHOT >/dev/null
    nh eval 'hl.monitor({ output = "GREMSHOT", mode = "1920x1200@60", position = "0x0", scale = 1.5 })' >/dev/null
    sleep 0.5
    for m in $(nh monitors -j | python3 -c 'import json,sys;print(" ".join(m["name"] for m in json.load(sys.stdin) if m["name"]!="GREMSHOT"))'); do
        nh eval "hl.monitor({ output = \"$m\", disabled = true })" >/dev/null
    done
    echo "nested: $(inst) on $(wl)"
    ;;
run)
    shift
    nh dispatch "hl.dsp.exec_cmd(\"$*\")" >/dev/null ;;
hypr)
    shift; nh eval "$*" ;;
ctl)
    shift; nh "$@" ;;
shot)
    [ -n "$(wl)" ] || { echo "preview-nested: not running" >&2; exit 1; }
    WAYLAND_DISPLAY=$(wl) grim -o GREMSHOT "${2:-$RUN/shot.png}" ;;
killqs)
    # qs processes started inside the nested session only (never the real one)
    w=$(wl)
    [ -n "$w" ] || exit 0
    for p in $(pgrep -x qs); do
        tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WAYLAND_DISPLAY=$w" && kill "$p"
    done
    ;;
stop)
    "$0" killqs
    [ -f "$RUN/pid" ] && kill "$(cat "$RUN/pid")" 2>/dev/null || true
    hyprctl eval 'if GREM_PREVIEW_RULE then GREM_PREVIEW_RULE:set_enabled(false) end' >/dev/null || true
    rm -f "$RUN/pid" "$RUN/instance" "$RUN/wayland"
    ;;
*) sed -n 2,13p "$0" ;;
esac
