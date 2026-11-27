#!/usr/bin/env bash
# gremurin boot look: GRUB carousel menu + Plymouth animation + UKI splash. Needs root:
#   sudo ./install-boot.sh               install (run python3 boot/build.py first if boot/build is missing)
#   sudo ./install-boot.sh --uninstall   put back what was there before
#
# what it touches (all recorded in /etc/gremurin-boot.state for --uninstall):
#   /boot/grub/themes/gremurin                     GRUB theme (+ icons/gslotN.png drawn by grub-mkconfig)
#   /usr/share/gremurin/grub/gremurin-menu.py      menu generator, run from /etc/grub.d/09_gremurin
#   /etc/grub.d/{15_uki,30_uefi-firmware,31_efi_bootnext}  made non-executable: 09_gremurin makes those entries
#   /etc/pacman.d/hooks/gremurin-grub*.hook        keep that after a grub upgrade; redraw after a kernel upgrade
#   /etc/default/grub                              GRUB_THEME
#   /usr/share/plymouth/themes/gremurin + /etc/plymouth/plymouthd.conf
#   /etc/mkinitcpio.d/linux.preset                 --splash picture of the UKI
set -euo pipefail
REPO=$(cd "$(dirname "$0")" && pwd)
BUILD=$REPO/boot/build
STATE=/etc/gremurin-boot.state
GRUBD=/etc/grub.d
STOCK="15_uki 30_uefi-firmware 31_efi_bootnext"
THEME_DST=/boot/grub/themes/gremurin
SHARE=/usr/share/gremurin
PRESET=/etc/mkinitcpio.d/linux.preset
CFG=/etc/default/grub
PLYCONF=/etc/plymouth/plymouthd.conf

[ "$(id -u)" = 0 ] || { echo "run it with sudo: sudo $0 $*"; exit 1; }

set_kv() {  # set_kv FILE KEY VALUE  (KEY=VALUE line, replaced or appended)
    if grep -qE "^#?\s*$2=" "$1"; then sed -i -E "s|^#?\s*$2=.*|$2=$3|" "$1"; else echo "$2=$3" >> "$1"; fi
}

regen() {
    echo "== grub-mkconfig"
    grub-mkconfig -o /boot/grub/grub.cfg
    echo "== menu entries now:"
    grep -E "^\s*menuentry" /boot/grub/grub.cfg | sed -E "s/^\s*menuentry '([^']*)'.*/   \1/" || true
}

if [ "${1:-}" = "--uninstall" ]; then
    [ -f "$STATE" ] || { echo "nothing to undo ($STATE missing)"; exit 1; }
    # shellcheck disable=SC1090
    . "$STATE"
    for s in $STOCK; do
        case " $WAS_EXEC " in *" $s "*) [ -f "$GRUBD/$s" ] && chmod +x "$GRUBD/$s" ;; esac
    done
    rm -f "$GRUBD/09_gremurin" /etc/pacman.d/hooks/gremurin-grub.hook /etc/pacman.d/hooks/gremurin-grub-redraw.hook
    set_kv "$CFG" GRUB_THEME "$OLD_GRUB_THEME"
    [ -n "$OLD_PLY_THEME" ] && sed -i -E "s|^Theme=.*|Theme=$OLD_PLY_THEME|" "$PLYCONF"
    if [ -n "$OLD_SPLASH" ]; then sed -i -E "s|--splash [^ \"]+|--splash $OLD_SPLASH|" "$PRESET"
    else sed -i -E "s|--splash [^ \"]+ ?||" "$PRESET"; fi
    rm -rf "$THEME_DST" /usr/share/plymouth/themes/gremurin "$SHARE/grub" "$SHARE/splash.bmp"
    rmdir "$SHARE" 2>/dev/null || true
    rm -f "$STATE"
    regen
    mkinitcpio -P
    echo "== gremurin boot look removed"
    exit 0
fi

[ -f "$BUILD/grub/gremurin/theme.txt" ] && [ -f "$BUILD/plymouth/gremurin/gremurin.script" ] \
    || { echo "no build yet -- run (as your user): python3 boot/build.py"; exit 1; }
command -v python3 >/dev/null && python3 -c "import PIL" 2>/dev/null \
    || { echo "needs python + python-pillow (pacman -S python-pillow)"; exit 1; }

# remember the previous state once (a reinstall keeps the first one)
if [ ! -f "$STATE" ]; then
    was=""
    for s in $STOCK; do [ -x "$GRUBD/$s" ] && was="$was $s"; done
    {
        echo "WAS_EXEC=\"${was# }\""
        echo "OLD_GRUB_THEME='$(sed -n 's/^GRUB_THEME=//p' "$CFG" | tail -n1)'"
        echo "OLD_PLY_THEME='$(sed -n 's/^Theme=//p' "$PLYCONF" 2>/dev/null | tail -n1)'"
        echo "OLD_SPLASH='$(grep -oE -- '--splash [^ "]+' "$PRESET" 2>/dev/null | head -n1 | cut -d' ' -f2)'"
    } > "$STATE"
    cp "$CFG" "$CFG.pre-gremurin" 2>/dev/null || true
    echo "== previous state saved in $STATE"
fi

echo "== GRUB theme -> $THEME_DST"
rm -rf "$THEME_DST"
mkdir -p "$THEME_DST"
cp -r "$BUILD/grub/gremurin/." "$THEME_DST/"
install -Dm755 "$REPO/boot/grub/gremurin-menu.py" "$SHARE/grub/gremurin-menu.py"
install -Dm755 "$REPO/boot/grub/09_gremurin" "$GRUBD/09_gremurin"
for s in $STOCK; do [ -f "$GRUBD/$s" ] && chmod -x "$GRUBD/$s"; done
mkdir -p /etc/pacman.d/hooks
cat > /etc/pacman.d/hooks/gremurin-grub.hook <<'EOF'
# gremurin: /etc/grub.d/09_gremurin makes these entries; a grub upgrade makes the stock scripts executable again
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = grub

[Action]
Description = Keeping the stock GRUB entry scripts off (gremurin carousel)...
When = PostTransaction
Exec = /usr/bin/chmod -fx /etc/grub.d/30_uefi-firmware /etc/grub.d/31_efi_bootnext
EOF
cat > /etc/pacman.d/hooks/gremurin-grub-redraw.hook <<'EOF'
# gremurin: the menu cards show the kernel version; redraw them after the UKI is rebuilt
# (sorts after 90-mkinitcpio-install.hook)
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = linux
Target = linux-lts
Target = linux-zen

[Action]
Description = Redrawing the gremurin GRUB menu...
When = PostTransaction
Exec = /usr/bin/grub-mkconfig -o /boot/grub/grub.cfg
EOF
set_kv "$CFG" GRUB_THEME "\"$THEME_DST/theme.txt\""
grep -qE '^GRUB_GFXMODE=' "$CFG" || set_kv "$CFG" GRUB_GFXMODE "auto"
regen
grep -q "gremurin: entries" /boot/grub/grub.cfg && grep -q "chainloader /EFI/Linux/" /boot/grub/grub.cfg \
    || echo "!! the carousel entries are missing -- the stock entries were used instead (see the messages above)"

echo "== Plymouth theme"
rm -rf /usr/share/plymouth/themes/gremurin
mkdir -p /usr/share/plymouth/themes/gremurin /etc/plymouth
cp "$BUILD/plymouth/gremurin/"* /usr/share/plymouth/themes/gremurin/
if [ -f "$PLYCONF" ] && grep -q '^Theme=' "$PLYCONF"; then sed -i -E 's|^Theme=.*|Theme=gremurin|' "$PLYCONF"
else printf '[Daemon]\nTheme=gremurin\nShowDelay=0\n' > "$PLYCONF"; fi

echo "== UKI splash"
install -Dm644 "$BUILD/splash.bmp" "$SHARE/splash.bmp"
if [ -f "$PRESET" ] && grep -q '^default_uki=' "$PRESET"; then
    if grep -q -- '--splash' "$PRESET"; then sed -i -E "s|--splash [^ \"]+|--splash $SHARE/splash.bmp|" "$PRESET"
    elif grep -q '^default_options=' "$PRESET"; then sed -i -E "s|^default_options=\"|default_options=\"--splash $SHARE/splash.bmp |" "$PRESET"
    else echo "default_options=\"--splash $SHARE/splash.bmp\"" >> "$PRESET"; fi
    grep '^default_options=' "$PRESET"
fi
mkinitcpio -P
echo "== done. reboot to see it (sudo ./install-boot.sh --uninstall to go back)"
