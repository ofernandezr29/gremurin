-- pantallas.lua — what to do with an external screen (HDMI / DP / USB-C).
--
-- The shell's wizard (quickshell/gremurin/Screens.qml) pops up when a new screen
-- is plugged in and calls, through `hyprctl eval`:
--
--   GremPantallas.set("mirror" | "right" | "left" | "above" | "only-ext" | "only-int", "HDMI-A-1")
--
-- The choice is written to ~/.config/gremurin/pantallas.state so a config reload
-- puts it back, and when that screen goes away the laptop panel is switched back
-- on (otherwise "only-ext" + unplugging would leave you with a black screen).
--
-- Gotcha (Hyprland 0.57): hl.monitor() merges with the rule already there, so
-- leaving a mirror or a disabled state needs mirror = "none" / disabled = false
-- spelled out, or the old value sticks.

GremPantallas = GremPantallas or {}
local P = GremPantallas

P.state_file = (GREM_CFG or (os.getenv("HOME") .. "/.config")) .. "/gremurin/pantallas.state"
-- the laptop's own panel: Lua patterns (no "|" in Lua patterns, hence a list);
-- override in local.lua if yours isn't eDP/LVDS/DSI
P.internal_patterns = P.internal_patterns
    or (os.getenv("GREM_PANTALLAS_INTERNAL") and { os.getenv("GREM_PANTALLAS_INTERNAL") })
    or { "^eDP", "^LVDS", "^DSI" }
local function is_internal(name)
    for _, pat in ipairs(P.internal_patterns) do if name:match(pat) then return true end end
    return false
end
P.internal_spec = P.internal_spec or { mode = "preferred", scale = "auto" }
P.external_spec = P.external_spec or { mode = "preferred", scale = "auto" }

local MODES = { mirror = true, right = true, left = true, above = true, ["only-ext"] = true, ["only-int"] = true }

local function monitors()
    local ok, list = pcall(hl.get_monitors, { all = true })
    return ok and list or {}
end

function P.internal()
    for _, m in ipairs(monitors()) do
        if is_internal(m.name) then return m.name end
    end
end

local function connected(name)
    for _, m in ipairs(monitors()) do if m.name == name then return true end end
    return false
end

local function rule(output, spec, extra)
    local r = { output = output, mode = spec.mode, scale = spec.scale, disabled = false, mirror = "none" }
    for k, v in pairs(extra or {}) do r[k] = v end
    hl.monitor(r)
end

local function apply(mode, ext)
    local int = P.internal()
    if not int then return false, "no laptop panel found" end
    if mode == "only-ext" then
        rule(ext, P.external_spec, { position = "0x0" })
        hl.monitor({ output = int, disabled = true })
        return true
    end
    rule(int, P.internal_spec, { position = "0x0" })
    if mode == "only-int" then
        hl.monitor({ output = ext, disabled = true })
    elseif mode == "mirror" then
        rule(ext, P.external_spec, { position = "auto", mirror = int })
    else
        rule(ext, P.external_spec, { position = ({ right = "auto-right", left = "auto-left", above = "auto-up" })[mode] })
    end
    return true
end

local function save(mode, ext)
    local f = io.open(P.state_file, "w")
    if f then f:write(mode, " ", ext, "\n"); f:close() end
end

local function load_state()
    local f = io.open(P.state_file, "r")
    if not f then return end
    local line = f:read("l") or ""; f:close()
    return line:match("^(%S+) (%S+)$")
end

-- did it take? Changing the laptop panel's mode/scale and mirroring in one go
-- can lose the mirror (seen in the nested test), so check once and redo.
local function took(mode, ext)
    local int, e = nil, nil
    for _, m in ipairs(monitors()) do
        if m.name == ext then e = m elseif m.name == P.internal() then int = m end
    end
    if not e or not int then return true end
    if mode == "only-ext" then return not int.enabled and e.enabled end
    if mode == "only-int" then return int.enabled and not e.enabled end
    if mode == "mirror" then return int.enabled and e.is_mirror end
    return int.enabled and e.enabled and not e.is_mirror
end

local function check_later(mode, ext, tries)
    if P.check_timer then P.check_timer:set_enabled(false) end
    P.check_timer = hl.timer(function()
        if P.mode ~= mode or P.ext ~= ext then return end      -- changed meanwhile
        if not took(mode, ext) then
            apply(mode, ext)
            if tries > 1 then check_later(mode, ext, tries - 1) end
        end
    end, { timeout = 700, type = "oneshot" })
end

-- called by the wizard; returns "ok" / an error string (hyprctl eval prints it)
function P.set(mode, ext)
    if not MODES[mode] then return "unknown mode " .. tostring(mode) end
    if type(ext) ~= "string" or not connected(ext) then return "no such screen " .. tostring(ext) end
    if is_internal(ext) then return "that's the laptop panel" end
    local ok, err = apply(mode, ext)
    if not ok then return err end
    P.mode, P.ext = mode, ext
    save(mode, ext)
    check_later(mode, ext, 2)
    return "ok"
end

-- the laptop panel back to normal (used on unplug)
function P.reset()
    local int = P.internal()
    if int then rule(int, P.internal_spec, { position = "0x0" }) end
    P.mode, P.ext = nil, nil
    os.remove(P.state_file)
end

-- current choice, for the wizard: "mode ext" or ""
function P.status()
    return P.mode and (P.mode .. " " .. P.ext) or ""
end

-- config (re)load: put the last choice back if that screen is still there
do
    local mode, ext = load_state()
    if mode and MODES[mode] and connected(ext) then
        if apply(mode, ext) then P.mode, P.ext = mode, ext end
    elseif mode and #monitors() > 0 then
        os.remove(P.state_file)   -- started without it plugged in: forget it
    end
end

-- unplugged: if it was the screen we configured (or nothing is lit any more),
-- switch the laptop panel back on. Registered on every load: a config reload
-- drops the old handlers (a duplicate would be harmless anyway — reset is idempotent).
-- (the callback gets the monitor that's leaving; it's still in get_monitors() then)
hl.on("monitor.removed", function(gone)
    local name = gone and gone.name
    if P.ext and name == P.ext then P.reset(); return end
    local lit = false
    for _, m in ipairs(monitors()) do
        if m.enabled and m.name ~= name and m.name ~= "FALLBACK" then lit = true end
    end
    if not lit then P.reset() end
end)
