-- Keybinds. SUPER is the gremlin key.
-- desc = "group: label"  → shown in the Super+H cheat sheet under that group.
-- desc = "group: label [keys]" overrides how the keys are printed (for bind loops).
-- Binds without a "group:" prefix (e.g. from local.lua) land in "yours".
local M = "SUPER"
local function exec(cmd) return hl.dsp.exec_cmd(cmd) end
local function qs(target, fn) return exec("qs -c gremurin ipc call " .. target .. " " .. fn) end

-- apps
hl.bind(M .. " + Return",        exec(terminal),    { desc = "apps: terminal" })
hl.bind(M .. " + E",             exec(fileManager), { desc = "apps: files" })
hl.bind(M .. " + B",             exec(browser),     { desc = "apps: browser" })
hl.bind(M .. " + Space",         exec(launcher),    { desc = "apps: app launcher" })
hl.bind(M .. " + R",             exec(launcher),    { desc = "apps: app launcher" })
hl.bind(M .. " + period",        exec(GREM_BIN .. "grem-emoji"), { desc = "apps: kaomoji & emoji" })

-- shell
hl.bind(M .. " + H",             qs("keys", "toggle"),   { desc = "shell: this cheat sheet" })
hl.bind(M .. " + Escape",        qs("power", "toggle"),  { desc = "shell: power menu" })
hl.bind(M .. " + N",             qs("notifs", "toggle"), { desc = "shell: gremlin mail" })
hl.bind(M .. " + SHIFT + N",     qs("notifs", "dnd"),    { desc = "shell: do not disturb" })
hl.bind(M .. " + SHIFT + P",     qs("screens", "open"),  { desc = "shell: screens (mirror / extend)" })
hl.bind(M .. " + C",             qs("clip", "toggle"),   { desc = "shell: clipboard history" })
hl.bind(M .. " + O",             qs("oshi", "toggle"),   { desc = "shell: oshi tv (hololive streams)" })
hl.bind(M .. " + I",             exec(GREM_BIN .. "grem-armario"), { desc = "shell: armario (gremurin settings)" })
hl.bind("XF86Display",           qs("screens", "open"))
hl.bind(M .. " + L",             exec("loginctl lock-session"), { desc = "shell: lock" })
hl.bind(M .. " + W",             exec(GREM_BIN .. "grem-wall next"), { desc = "shell: next wallpaper" })
hl.bind(M .. " + SHIFT + W",     exec(GREM_BIN .. "grem-wall toggle"), { desc = "shell: night / day" })
hl.bind(M .. " + SHIFT + R",     exec("pkill -x qs; qs -c gremurin -d"), { desc = "shell: restart the shell" })

-- screenshots
hl.bind("Print",                 exec(GREM_BIN .. "grem-shot screen"), { desc = "screenshots: whole screen" })
hl.bind(M .. " + SHIFT + S",     exec(GREM_BIN .. "grem-shot region"), { desc = "screenshots: region" })
hl.bind(M .. " + Print",         exec(GREM_BIN .. "grem-shot window"), { desc = "screenshots: active window" })
hl.bind(M .. " + ALT + S",       qs("rec", "toggle"),    { desc = "screenshots: record screen / stop" })

-- windows
hl.bind(M .. " + Q",             hl.dsp.window.close(),                   { desc = "windows: close" })
hl.bind(M .. " + F",             hl.dsp.window.fullscreen(),              { desc = "windows: fullscreen" })
hl.bind(M .. " + V",             hl.dsp.window.float({ action = "toggle" }), { desc = "windows: float / tile" })
hl.bind(M .. " + P",             hl.dsp.window.pseudo(),                  { desc = "windows: pseudotile" })
hl.bind(M .. " + J",             hl.dsp.layout("togglesplit"),            { desc = "windows: flip split" })
hl.bind(M .. " + G",             hl.dsp.group.toggle(),                   { desc = "windows: group" })
hl.bind(M .. " + Tab",           hl.dsp.group.next(),                     { desc = "windows: next in group" })

for _, d in ipairs({ "left", "right", "up", "down" }) do
    local first = d == "left"
    hl.bind(M .. " + " .. d,           hl.dsp.focus({ direction = d }),
            first and { desc = "windows: move focus [SUPER + ← ↑ → ↓]" } or nil)
    hl.bind(M .. " + SHIFT + " .. d,   hl.dsp.window.swap({ direction = d }),
            first and { desc = "windows: swap window [SUPER + SHIFT + ← ↑ → ↓]" } or nil)
end
hl.bind(M .. " + mouse:272",     hl.dsp.window.drag(),   { mouse = true, desc = "windows: drag window [SUPER + left drag]" })
hl.bind(M .. " + mouse:273",     hl.dsp.window.resize(), { mouse = true, desc = "windows: resize window [SUPER + right drag]" })

-- workspaces
for i = 1, 10 do
    local key = i % 10
    hl.bind(M .. " + " .. key,           hl.dsp.focus({ workspace = i }),
            i == 1 and { desc = "workspaces: go to 1…10 [SUPER + 1…0]" } or nil)
    hl.bind(M .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }),
            i == 1 and { desc = "workspaces: send window to 1…10 [SUPER + SHIFT + 1…0]" } or nil)
end
hl.bind(M .. " + mouse_down",    hl.dsp.focus({ workspace = "e+1" }), { desc = "workspaces: next / previous [SUPER + scroll]" })
hl.bind(M .. " + mouse_up",      hl.dsp.focus({ workspace = "e-1" }))

-- the grem pocket (scratchpad)
hl.bind(M .. " + S",             hl.dsp.workspace.toggle_special("grem"),            { desc = "workspaces: grem pocket" })
hl.bind(M .. " + SHIFT + G",     hl.dsp.window.move({ workspace = "special:grem" }), { desc = "workspaces: send to grem pocket" })

-- media / hardware keys (the shell shows its own volume band-aid)
local L = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  exec("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"),
        { locked = true, repeating = true, desc = "media: volume up / down [volume keys]" })
hl.bind("XF86AudioLowerVolume",  exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), L)
hl.bind("XF86AudioMute",         exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, desc = "media: mute [mute]" })
hl.bind("XF86AudioMicMute",      exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, desc = "media: mute mic [mic mute]" })
hl.bind("XF86MonBrightnessUp",   exec("brightnessctl -e4 -n2 set 5%+"),
        { locked = true, repeating = true, desc = "media: brightness up / down [brightness keys]" })
hl.bind("XF86MonBrightnessDown", exec("brightnessctl -e4 -n2 set 5%-"), L)
hl.bind("XF86AudioPlay",         exec("playerctl play-pause"), { locked = true, desc = "media: play / pause [play]" })
hl.bind("XF86AudioPause",        exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",         exec("playerctl next"),       { locked = true, desc = "media: next / previous [next / prev]" })
hl.bind("XF86AudioPrev",         exec("playerctl previous"),   { locked = true })
