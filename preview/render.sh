#!/bin/sh
# Offscreen render of a preview QML scene: render.sh Scene.qml out.png
# Copies the shell into a scratch dir with qmldirs so plain qml6 finds the
# Theme singleton (Quickshell does this on its own).
set -e
[ -n "${DEBUG:-}" ] && set -x
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
cp -r "$here/../config/quickshell/gremurin" "$tmp/shell"
printf 'singleton Theme 1.0 Theme.qml\n' > "$tmp/shell/qmldir"
cp "$here"/*.qml "$tmp/" 2>/dev/null || true
cp -r "$here/../wallpapers" "$tmp/wallpapers"
QML_IMPORT_PATH="$here/stub" QT_QPA_PLATFORM=offscreen QT_SCALE_FACTOR=${SCALE:-1.5} \
  qml6 "$tmp/$(basename "$1")" -- ${EXTRA:-} "$(realpath -m "$2")"
rm -rf "$tmp"
