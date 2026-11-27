-- ┌──────────────────────────────────────────────────────────┐
-- │  gremurin — a Gigi Murin rice for Hyprland (Lua config)  │
-- │  "huh? but it was funny! don't get mad at me!"           │
-- └──────────────────────────────────────────────────────────┘
-- Everything lives in ./gremurin/. Put your own tweaks in
-- ~/.config/gremurin/local.lua (loaded last, the installer never touches it).

local here = (debug and debug.getinfo(1, "S").source:match("^@(.*/)")) or (os.getenv("HOME") .. "/.config/hypr/")
GREM_DIR = here .. "gremurin/"

local function load(name, optional, path)
    path = path or (GREM_DIR .. name .. ".lua")
    local f = io.open(path, "r")
    if not f then
        if not optional then hl.notification.create({ text = "gremurin: missing " .. path, timeout = 8000 }) end
        return
    end
    f:close()
    dofile(path)
end

load("colors")
load("apps")
load("look")
load("pantallas")
load("input")
load("rules")
load("binds")
load("autostart")
load("local", true, (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/gremurin/local.lua")
