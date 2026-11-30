#!/usr/bin/env bash
# gremurin installer — copies (or links) the dotfiles into ~/.config.
# Every file it would overwrite is first moved to <file>.pre-gremurin.
#
#   ./install.sh            install (copy)
#   ./install.sh --link     symlink instead of copy (edits in the repo apply live)
#   ./install.sh --gtk      also install the GTK 3/4 theme (gtk.css; CyberArch's is kept as .pre-gremurin)
#   ./install.sh --dry-run  only print what would happen
#   ./install.sh --uninstall  put the .pre-gremurin backups back
set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
CFG=${XDG_CONFIG_HOME:-$HOME/.config}
MODE=copy GTK=0 DRY=0 UNINSTALL=0
for a in "$@"; do
    case $a in
        --link) MODE=link ;;
        --gtk) GTK=1 ;;
        --dry-run|-n) DRY=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help) sed -n 2,10p "$0"; exit 0 ;;
        *) echo "unknown option $a"; exit 1 ;;
    esac
done

say() { printf '\033[38;2;255;140;26m▌\033[0m %s\n' "$*"; }
run() { if [ $DRY = 1 ]; then echo "   would: $*"; else "$@"; fi; }

# src (in repo) -> dst (in $HOME)
PAIRS=(
    "config/hypr/hyprland.lua            $CFG/hypr/hyprland.lua"
    "config/hypr/gremurin                $CFG/hypr/gremurin"
    "config/quickshell/gremurin          $CFG/quickshell/gremurin"
    "config/gremurin/bin                 $CFG/gremurin/bin"
    "config/gremurin/emoji.txt           $CFG/gremurin/emoji.txt"
    "wallpapers                          $CFG/gremurin/wallpapers"
    "assets/grem.png                     $CFG/gremurin/grem.png"
    "assets/grem-eepy.png                $CFG/gremurin/grem-eepy.png"
    "assets/gigi                         $CFG/gremurin/gigi"
    "assets/iconos                       $CFG/gremurin/iconos"
    "config/kitty/kitty.conf             $CFG/kitty/kitty.conf"
    "config/kitty/gremurin.conf          $CFG/kitty/gremurin.conf"
    "config/alacritty/alacritty.toml     $CFG/alacritty/alacritty.toml"
    "config/rofi/gremurin.rasi           $CFG/rofi/gremurin.rasi"
    "config/fastfetch/config.jsonc       $CFG/fastfetch/config.jsonc"
    "config/fastfetch/config-ascii.jsonc $CFG/fastfetch/config-ascii.jsonc"
    "config/fastfetch/grem.txt           $CFG/fastfetch/grem.txt"
    "config/btop/themes/gremurin.theme   $CFG/btop/themes/gremurin.theme"
    "config/spicetify/Gremurin           $CFG/spicetify/Themes/Gremurin"
    "config/spicetify/CustomApps/letras  $CFG/spicetify/CustomApps/letras"
    "config/spicetify/CustomApps/estrenos $CFG/spicetify/CustomApps/estrenos"
    "config/betterdiscord/Gremurin.theme.css $CFG/BetterDiscord/themes/Gremurin.theme.css"
    "config/betterdiscord/plugins/GremSync.plugin.js       $CFG/BetterDiscord/plugins/GremSync.plugin.js"
    "config/betterdiscord/plugins/GremStickers.plugin.js   $CFG/BetterDiscord/plugins/GremStickers.plugin.js"
    "config/betterdiscord/plugins/GremUtiles.plugin.js     $CFG/BetterDiscord/plugins/GremUtiles.plugin.js"
    "config/betterdiscord/plugins/PupitreEstado.plugin.js  $CFG/BetterDiscord/plugins/PupitreEstado.plugin.js"
    "config/betterdiscord/plugins/KotobaFurigana.plugin.js $CFG/BetterDiscord/plugins/KotobaFurigana.plugin.js"
    "assets/stickers                     $(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Stickers/Grem"
)

if [ $UNINSTALL = 1 ]; then
    for p in "${PAIRS[@]}"; do
        read -r _ dst <<<"$p"
        if [ -e "$dst.pre-gremurin" ] || [ -L "$dst.pre-gremurin" ]; then
            say "restore $dst"; run rm -rf "$dst"; run mv "$dst.pre-gremurin" "$dst"
        elif [ -e "$dst" ] || [ -L "$dst" ]; then
            say "remove  $dst"; run rm -rf "$dst"
        fi
    done
    for v in 3.0 4.0; do
        f="$CFG/gtk-$v/gtk.css"
        [ -f "$f.pre-gremurin" ] && run mv "$f.pre-gremurin" "$f"
        run rm -f "$CFG/gtk-$v/gremurin.css"
    done
    run rm -f "$CFG/gremurin/.installed"
    say "done. log out and back in (or reload Hyprland) to get your old setup."
    exit 0
fi

# dependencies (just a report, nothing is installed for you)
missing=()
for b in Hyprland qs rofi kitty hyprlock hypridle fastfetch grim slurp wl-copy notify-send brightnessctl playerctl wpctl nmcli; do
    command -v "$b" >/dev/null 2>&1 || missing+=("$b")
done
command -v awww >/dev/null 2>&1 || command -v swww >/dev/null 2>&1 || missing+=("awww|swww")
fc-list | grep -i "Symbols Nerd Font" >/dev/null || missing+=("ttf-nerd-fonts-symbols")
fc-list | grep -i "ComicShannsMono Nerd" >/dev/null || missing+=("ttf-comicshanns-nerd")
if [ ${#missing[@]} -gt 0 ]; then
    say "missing (install them with pacman/yay): ${missing[*]}"
fi

say "installing gremurin ($MODE) into $CFG"
MANIFEST="$CFG/gremurin/.installed"   # what we put there ourselves (re-installs don't back these up)
for p in "${PAIRS[@]}"; do
    read -r src dst <<<"$p"
    run mkdir -p "$(dirname "$dst")"
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$REPO/$src" ]; then continue; fi
    ours=0; grep -qxF "$dst" "$MANIFEST" 2>/dev/null && ours=1
    # build the new copy next to it first, then swap, so a running Hyprland
    # (which reloads on change) never sees the file missing
    tmp="$dst.gremurin-new"
    run rm -rf "$tmp"
    if [ $MODE = link ]; then run ln -s "$REPO/$src" "$tmp"; else run cp -r "$REPO/$src" "$tmp"; fi
    if [ $ours = 0 ] && { [ -e "$dst" ] || [ -L "$dst" ]; } && [ ! -e "$dst.pre-gremurin" ]; then
        say "backup  $dst → $(basename "$dst").pre-gremurin"
        run mv "$dst" "$dst.pre-gremurin"
    elif [ -d "$dst" ] && [ ! -L "$dst" ]; then
        run rm -rf "$dst"
    fi
    run mv -fT "$tmp" "$dst"
    if [ $DRY = 0 ] && [ $ours = 0 ]; then mkdir -p "$(dirname "$MANIFEST")"; echo "$dst" >> "$MANIFEST"; fi
done

# the grem pictures also live next to the shell widgets already; fonts:
run mkdir -p "$HOME/.local/share/fonts/gremurin"
run cp "$REPO/fonts/Gluten.ttf" "$REPO/fonts/Gluten-OFL.txt" "$HOME/.local/share/fonts/gremurin/"
run fc-cache -f "$HOME/.local/share/fonts/gremurin" >/dev/null

# btop: select the theme if btop.conf exists
if [ -f "$CFG/btop/btop.conf" ]; then
    run sed -i 's/^color_theme = .*/color_theme = "gremurin"/' "$CFG/btop/btop.conf"
fi

if [ $GTK = 1 ]; then
    # the whole GTK 3/4 theme (replaces CyberArch's gtk.css; the old one is kept as .pre-gremurin)
    for v in 3.0 4.0; do
        f="$CFG/gtk-$v/gtk.css"
        run mkdir -p "$CFG/gtk-$v"
        [ -e "$f" ] && [ ! -e "$f.pre-gremurin" ] && run cp "$f" "$f.pre-gremurin"
        run cp "$REPO/config/gtk-$v/gtk.css" "$f"
        run rm -f "$CFG/gtk-$v/gremurin.css"
    done
    # Epiphany (GNOME Web): its own pages (new tab, errors, about:) via the user stylesheet
    # (build it with scripts/make-epiphany.py); the browser UI itself follows gtk-4.0/gtk.css
    if command -v epiphany >/dev/null; then
        d="${XDG_DATA_HOME:-$HOME/.local/share}/epiphany"
        run mkdir -p "$d"
        run cp "$REPO/config/epiphany/user-stylesheet.css" "$d/user-stylesheet.css"
        run gsettings set org.gnome.Epiphany.web:/org/gnome/epiphany/web/ enable-user-css true
        run gsettings set org.gnome.Epiphany.reader color-scheme dark
    fi
fi

say "done! log out and pick Hyprland, or run:  hyprctl reload  then  qs -c gremurin -d"
say "your own tweaks go in $CFG/gremurin/local.lua"
