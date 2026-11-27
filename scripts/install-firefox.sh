#!/usr/bin/env bash
# Firefox theme: copies config/firefox/chrome into the default profile and
# turns on userChrome/userContent via user.js. Restart Firefox afterwards.
#   scripts/install-firefox.sh [PROFILE_DIR]      install
#   scripts/install-firefox.sh --uninstall [DIR]  remove (old chrome/ is restored)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
UN=0; [ "${1:-}" = --uninstall ] && { UN=1; shift; }
find_profile() {
    for base in "${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox" "$HOME/.mozilla/firefox"; do
        [ -f "$base/installs.ini" ] || continue
        p=$(sed -n 's/^Default=//p' "$base/installs.ini" | head -1)
        [ -n "$p" ] && { echo "$base/$p"; return; }
    done
}
P=${1:-$(find_profile)}
[ -d "$P" ] || { echo "no Firefox profile found (pass its folder)"; exit 1; }
MARK="// gremurin"
if [ $UN = 1 ]; then
    rm -rf "$P/chrome"
    [ -d "$P/chrome.pre-gremurin" ] && mv "$P/chrome.pre-gremurin" "$P/chrome"
    [ -f "$P/user.js" ] && sed -i "\|$MARK|d" "$P/user.js"
    echo "removed from $P — restart Firefox"; exit 0
fi
if [ -d "$P/chrome" ] && [ ! -f "$P/chrome/.gremurin" ] && [ ! -d "$P/chrome.pre-gremurin" ]; then
    mv "$P/chrome" "$P/chrome.pre-gremurin"
fi
rm -rf "$P/chrome"; cp -r "$REPO/config/firefox/chrome" "$P/chrome"; touch "$P/chrome/.gremurin"
touch "$P/user.js"; sed -i "\|$MARK|d" "$P/user.js"
cat >> "$P/user.js" <<PREFS
user_pref("toolkit.legacyUserCustomizations.stylesheets", true); $MARK
user_pref("svg.context-properties.content.enabled", true); $MARK
user_pref("browser.theme.content-theme", 0); $MARK
user_pref("browser.theme.toolbar-theme", 0); $MARK
PREFS
echo "installed into $P — restart Firefox"
