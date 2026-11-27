#!/usr/bin/env bash
# gremurin SDDM login theme. Needs root:
#   sudo ./install-login.sh            install + select it
#   sudo ./install-login.sh --uninstall  go back to the previous theme
set -euo pipefail
REPO=$(cd "$(dirname "$0")" && pwd)
DEST=/usr/share/sddm/themes/gremurin
CONF=/etc/sddm.conf.d/99-gremurin.conf   # sorts last, so it wins over other Current= lines

[ "$(id -u)" = 0 ] || { echo "run it with sudo"; exit 1; }

if [ "${1:-}" = "--uninstall" ]; then
    rm -rf "$DEST" "$CONF"
    echo "gremurin login removed; SDDM uses its previous theme again."
    exit 0
fi

mkdir -p "$DEST" /etc/sddm.conf.d
cp "$REPO"/config/sddm/gremurin/{Main.qml,metadata.desktop,theme.conf} "$DEST/"
cp "$REPO/fonts/Gluten.ttf" "$REPO/fonts/Gluten-OFL.txt" "$DEST/"
cp "$REPO/assets/gigi/gigi-pfp.png" "$DEST/gigi-pfp.png"
cp "$REPO/wallpapers/lock/gremurin-login.png" "$DEST/gremurin-login.png"
# the «telón» (Gigi's hood zipping open / shut), shared with the shell and Plymouth
rm -rf "$DEST/telon"; mkdir -p "$DEST/telon"
cp "$REPO"/config/quickshell/gremurin/telon/{Telon.qml,*.png,telon.json} "$DEST/telon/"
chmod -R a+rX "$DEST"
cat > "$CONF" <<CONF
[Theme]
Current=gremurin
CONF
echo "gremurin login installed. Preview it with:"
echo "  sddm-greeter-qt6 --test-mode --theme $DEST"
