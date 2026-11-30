# gremurin

A Hyprland rice built around **Gigi Murin** (hololive -Justice-) and her fan mascot, the **Grem**.
Everything here was made from scratch: the shell, the art and the configs.

> *"Huh? But it was funny! Don't get mad at me!"*

![desktop](docs/screenshots/desk1.png)

| | |
|---|---|
| ![launcher](docs/screenshots/rofi.png) | ![power](docs/screenshots/power.png) |
| ![lock](docs/screenshots/lock.png) | ![notifications](docs/screenshots/desk2.png) |
| ![night](docs/screenshots/empty-night.png) | ![day](docs/screenshots/empty-day.png) |

## Quick start

Arch Linux, Hyprland ≥ 0.57 (Lua config).

```sh
git clone https://github.com/ofernandezr29/gremurin.git
cd gremurin

sudo pacman -S --needed hyprland quickshell rofi kitty hyprlock hypridle awww fastfetch \
    grim slurp wl-clipboard cliphist wf-recorder libnotify brightnessctl playerctl \
    wireplumber networkmanager upower power-profiles-daemon python librsvg curl \
    ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono
# terminal font: ComicShannsMono Nerd Font (https://www.nerdfonts.com/font-downloads)

./install.sh --dry-run   # look first
./install.sh --gtk       # install (everything it replaces is kept as *.pre-gremurin)
```

Log out and pick Hyprland, or `hyprctl reload` + `qs -c gremurin -d` in a running session.
Login screen, boot splash and the app themes (Spotify, Discord, Epiphany, Firefox) are optional
and have their own steps below. `./install.sh --uninstall` puts your old files back.

## Design

| motif | where |
|---|---|
| orange hoodie `#ff8c1a` | active borders, workspace band-aid, power sheet, hard shadows |
| band-aids (yellow `#ffd447` / orange) | every bar module is a band-aid: adhesive tabs with perforations and a cream gauze pad |
| black + orange striped sock | wallpaper band, lock screen, power sheet header |
| red-pink eyes `#f0386b` | active workspace "eye", power button, errors, critical notifications |
| chocolate hair `#241812` / `#6b4430` | backgrounds, inactive borders |
| the Grem | launcher button, fastfetch logo, notification fallback icon, rofi, lock screen (asleep) |

The Grem is redrawn as vector art (`scripts/make-grem.py`) from the official 1st-anniversary
grem plushie: yellow dome with a white lower half, flat white flippers, one dot eye and one
X eye, orange cheeks, a little cat "ω" mouth with the tongue out; from the side a long body
with two brown stripes and a tail that fades to black with a three-lobed tip.

Fonts: **Gluten** (OFL, bundled in `fonts/`) for UI, **ComicShannsMono Nerd Font** for the
terminal, **Symbols Nerd Font** for icons.

## What's inside

```
config/hypr/hyprland.lua        entry point (Hyprland ≥ 0.57, Lua config)
config/hypr/gremurin/           colors, apps, look (curves/animations), input, rules, binds,
                                autostart, hyprlock.conf, hypridle.conf
config/quickshell/gremurin/     the shell (Quickshell): band-aid bar, notifications +
                                "gremlin mail" history, power sheet, volume OSD
config/gremurin/bin/            grem-launch (rofi) · grem-wall · grem-shot · grem-emoji · grem-cal
config/rofi/gremurin.rasi       launcher: "what are we breaking?"
config/kitty/                   colours + config
config/fastfetch/               image logo (kitty) and an ASCII-grem fallback
config/btop/themes/             btop theme
config/spicetify/Gremurin/      Spotify theme: hood top bar, pocket player, grem peeking
                                (edit user.src.css, then scripts/make-spicetify.py;
                                 spicetify config current_theme Gremurin color_scheme gremurin && spicetify apply)
config/epiphany/                Epiphany (GNOME Web) theme: dark pocket address bar, orange tabs, new-tab page
                                with the hood band and Gigi peeking, dark error / about / reader pages
                                (edit user-stylesheet.src.css, then scripts/make-epiphany.py; installed by --gtk)
config/firefox/chrome/          Firefox theme (userChrome/userContent): hood nav bar, cream address pill,
                                vertical tabs as a patch with the current tab a yellow sticker, page framed in orange
                                (scripts/install-firefox.sh [profile] / --uninstall; restart Firefox)
config/betterdiscord/           Discord theme (BetterDiscord): hood title bar, chocolate patches,
                                yellow sticker picks, grem peeking over the chat box, eepy grem in members
                                (edit Gremurin.src.css, then scripts/make-betterdiscord.py)
config/spicetify/CustomApps/letras/  lyrics page (mic button in the player): Spotify → LRCLIB → NetEase,
                                Japanese shown in romaji (kuromoji; dictionary fetched once from jsdelivr)
                                + study mode (furigana, tap a word → jisho, saved words with review),
                                  karaoke (full screen, grem hops on the beat) and the line that's
                                  playing in the bar's music pocket (grem-letras-puente, 127.0.0.1:47389)
                                (spicetify config custom_apps letras && spicetify apply)
config/spicetify/CustomApps/estrenos/  new releases of the artists you follow or listen to,
                                hololive / vocaloid filters, Gigi on top, notification twice a day
                                + «listas automáticas» (listas.js): keeps HOLOLIVE and VOCALOID playlists
                                  fed from Liked Songs + hololive/vocaloid releases; add-only, remembers
                                  what you remove; off until you press «activar» once
                                  + TOUHOU (arrangement circles, your saved Touhou playlists)
                                  «descubrir»: also whole hololive / vocaloid discographies (voicebanks +
                                  producers), incremental, playlists capped at 9,900 songs
config/gtk-3.0, gtk-4.0         optional libadwaita accent colours (--gtk)
wallpapers/                     night + day wallpapers, lock background
scripts/                        art generators and the nested preview tooling
```

## Install

```sh
./install.sh --dry-run   # see what it would do
./install.sh             # copy into ~/.config (anything replaced is kept as *.pre-gremurin)
./install.sh --link      # or symlink, so edits in this repo apply live
./install.sh --uninstall # put the backups back
```

Needs: `hyprland quickshell rofi kitty hyprlock hypridle awww (or swww) fastfetch grim slurp
wl-clipboard libnotify brightnessctl playerctl wireplumber networkmanager` and the fonts above.
Personal tweaks go in `~/.config/gremurin/local.lua` (loaded last, never overwritten).

## Login screen (SDDM)

![login](docs/screenshots/login.png)

```sh
sudo ./install-login.sh              # copies the theme to /usr/share/sddm/themes/gremurin and selects it
sudo ./install-login.sh --uninstall  # back to the previous theme
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/gremurin   # try it in a window
```

Gigi's pfp sits on the card and hops now and then; a wrong password shakes the card and turns
the field's edge red. Session picker under the card, nap / reboot / bye bye bottom right.
The greeter opens by unzipping the «telón» (below) and zips it shut again when you log in,
reboot or power off.

## Keys

| keys | does |
|---|---|
| `Super + Space` / `Super + R` | launcher |
| `Super + Return` | terminal |
| `Super + E` / `Super + B` | files / browser |
| `Super + Q` · `F` · `V` · `P` · `J` | close · fullscreen · float · pseudo · split |
| `Super + 1…0` / `+ Shift` | go to / send to workspace |
| `Super + S` / `Super + Shift + G` | grem pocket (scratchpad) / send there |
| `Super + G` / `Super + Tab` | group / next in group |
| `Super + N` / `+ Shift` | gremlin mail / do not disturb |
| `Super + H` | cheat sheet with every shortcut (read live from Hyprland) |
| `Super + Escape` | power sheet (← → enter, esc) |
| `Super + Shift + P` / display key | screens wizard: mirror · extend · only one (also pops up by itself when you plug in an HDMI/DP screen) |
| `Super + L` | lock |
| `Super + W` / `+ Shift` | next wallpaper / night ↔ day |
| `Super + .` | kaomoji & emoji picker |
| `Print` · `Super + Shift + S` · `Super + Print` | screenshot screen · region · window |
| `Super + Shift + R` | restart the shell |

Bar: click the Grem for apps (right click: next wallpaper), scroll the workspace band-aid,
scroll the status band-aid for volume (click: mute, right click: mixer), click the clock for a
calendar, bell = gremlin mail (right click: DND), red-pink eye = power sheet.

Screens: plug a screen in and «ooh, another screen!» asks what to do with it — mirror, extend
(left / right / above), only the new one, only the laptop (← → ↑ ↓, r = don't ask again, enter,
esc). After choosing it asks «looks ok?» and goes back by itself after 15 s if you can't see it.
Done by `hypr/gremurin/pantallas.lua` (`GremPantallas.set(mode, output)`; survives config
reloads, turns the laptop panel back on when you unplug) + `bin/grem-pantallas`; screens you
ticked are remembered in `~/.config/gremurin/pantallas.json` (`grem-pantallas forget-all`).

Shell IPC: `qs -c gremurin ipc call power toggle | screens open | notifs toggle | notifs dnd | notifs clear | notifs demo | osd volume`

## Preview without installing

`scripts/preview-nested.sh start` boots a second Hyprland inside the running one, parks its
window in a hidden special workspace, renders onto a headless 1920×1200@1.5 output and lets
you `shot out.png`. `scripts/scene-desk.sh` sets up the screenshot above. `stop` cleans up.

## Credits

Gigi Murin © COVER Corp. / hololive production; this is an unofficial fan project. The Grem
is the community's fan mascot. Gluten by Tyler Finck (SIL OFL 1.1).

The `wallpapers/gigi-*.jpg` fan art belongs to its artists (links in
[`wallpapers/CREDITOS.txt`](wallpapers/CREDITOS.txt)); it's here so the rice works out of the
box, not under this repo's licence. If you're one of the artists and want a piece removed,
open an issue and it goes.

The code and configs are MIT ([`LICENSE`](LICENSE)); fan art and hololive material are not covered.

## Boot: GRUB carousel + Plymouth

![grub](docs/screenshots/grub.png)
![plymouth](docs/screenshots/plymouth.png)

```sh
python3 boot/build.py        # art -> boot/build/ (as your user: needs rsvg-convert, grub-mkfont, Gluten)
sudo ./install-boot.sh       # GRUB theme + menu generator + Plymouth + UKI splash, then grub-mkconfig + mkinitcpio -P
sudo ./install-boot.sh --uninstall
```

GRUB can only list entries vertically, so the menu shows **one card at a time**: every entry gets its
own icon (`icons/gslotN.png`), a full-width strip with all the cards and entry N in the middle; the
entry's own text is pushed out of the menu box. ↑/↓ swaps the strip, so the cards slide sideways.
The strips depend on the entries, so `/etc/grub.d/09_gremurin` → `boot/grub/gremurin-menu.py` builds
the whole menu during `grub-mkconfig`: UKIs in `EFI/Linux` (title + kernel from their `.osrel`/`.uname`),
other loaders on the ESP (Windows, Ubuntu, Fedora, Debian…, with their own icons), a USB stick via
BootNext, firmware settings, restart, power off. If anything fails it prints the stock `uki` entries and
switches to `plain.txt` (a normal list), so the machine always boots.

Plymouth (`boot/plymouth/gremurin.script`): the same sticker cards slide by one at a time, the middle
one lights up; a grem hops along the band-aid progress bar ("nap time" on shutdown), password prompt included.

## The «telón»: Gigi's hood over the whole screen

`scripts/make-telon.py` → `config/quickshell/gremurin/telon/` (pictures + `Telon.qml`). The screen is
split in two orange halves held by a silver zipper; the slider (her pfp as the pull) runs along the
seam, zipped behind it, a V opening ahead. One look for every hand-over:

| when | what |
|---|---|
| boot (Plymouth) | starts shut, "gi murin!", unzips onto the card carousel |
| SDDM | starts shut ("who's there?"), unzips; zips shut on login / reboot / bye bye, reopens on a wrong password |
| session start (`Curtain.qml`) | once per login: shut, "gi murin!", unzips onto the desktop |
| power menu: log out / reboot / bye bye | zips shut ("see ya, gremlin" / "brb!" / "bye bye!"), then runs the command; reopens if the session is still there 9 s later (Esc reopens too) |
| shutdown / reboot (Plymouth) | stays shut, Gigi peeking over the zipper, z's floating up on power off |
| UKI splash (systemd-stub) | the shut hood, the very frame Plymouth starts from (1920x1200; skipped by the stub on smaller modes) |
| power menu: nap | zips shut ("nap time, see you"), suspends, unzips with "good morning!" once logind says it's awake |
| lock (`bin/grem-lock`, hypridle's `lock_cmd`) | snaps shut under hyprlock at once (no delay before sleep), unzips with "welcome back!" after unlocking |

On a fresh login the shell knows it synchronously (the start time inside `HYPRLAND_INSTANCE_SIGNATURE`),
so the hood is up on its first frame; Hyprland's background is hood orange and the wallpaper comes 1 s later.

`qs -c gremurin ipc call telon hola` / `telon test bye|brb|out|nap` to see it (test nap doesn't suspend); `touch ~/.config/gremurin/telon.off` turns the
session part off. Rebuild after changing the art: `python3 scripts/make-telon.py && python3 boot/build.py`,
then `./install.sh`, `sudo ./install-login.sh`, `sudo ./install-boot.sh`.

Testing without rebooting: GRUB in QEMU/OVMF headless (`grub-mkstandalone`, `-display none`, monitor
`screendump`/`sendkey`); Plymouth with its x11 renderer on a rootful Xwayland inside the nested preview.
