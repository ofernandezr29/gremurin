-- Look & feel: the focused window is a piece of the hoodie — thick orange edge with a glint running
-- round it, hard ink shadow and the hood ears (plugin/orejas); the rest stay dark brown. Bouncy grem motion.
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = { top = 24, right = 14, bottom = 14, left = 14 },   -- top room for the hood ears (plugin/orejas)
        border_size = 4,
        col = {
            -- hoodie orange (like the bar's band), with a lighter glint the borderangle loop carries round the window
            active_border   = { colors = { grem_rgba("orange"), grem_rgba("orange"), grem_rgba("red"), grem_rgba("orange"),
                                           grem_rgba("orange2"), grem_rgba("silver"), grem_rgba("orange2"), grem_rgba("orange") }, angle = 0 },
            inactive_border = grem_rgba("hair"),
        },
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        rounding       = 14,
        rounding_power = 2.4,
        active_opacity   = 1.0,
        inactive_opacity = 0.96,
        -- hard ink shadow like the bar's band and the ears, only under the active window
        shadow = {
            enabled        = true,
            sharp          = true,
            range          = 1,
            render_power   = 4,
            offset         = "7 7",
            color          = grem_rgba("ink", "ff"),
            color_inactive = grem_rgba("ink", "00"),
        },
        blur = {
            enabled  = true,
            size     = 5,
            passes   = 2,
            vibrancy = 0.2,
            popups   = true,
        },
        dim_special = 0.35,
        -- extra gremlin chaos: windows go jelly when dragged
        wobble = { enabled = false },
    },
    group = {
        col = {
            border_active   = grem_rgba("yellow"),
            border_inactive = grem_rgba("hair"),
        },
        groupbar = {
            font_family = "Gluten",
            font_size   = 11,
            height      = 18,
            text_color  = grem_rgba("ink"),
            col = {
                active   = grem_rgba("yellow"),
                inactive = grem_rgba("orange2", "cc"),
            },
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- the lock screen lives in the shell (Lock.qml): if the shell ever dies while locked, a new
        -- locker (hyprlock from a TTY) may take over instead of the red "lock died" screen
        allow_session_lock_restore = true,
        -- hood orange: what shows for the instant between the greeter zipping shut and the
        -- shell's «telón» coming up (the wallpaper is drawn under it right after)
        background_color        = "rgba(e88f2aff)",
        animate_manual_resizes  = true,
    },
})

-- curves: "pop" overshoots a little (a grem bouncing in), "zip" is quick
hl.curve("pop",    { type = "bezier", points = { {0.34, 1.56}, {0.64, 1} } })
hl.curve("zip",    { type = "bezier", points = { {0.05, 0.9},  {0.1, 1.05} } })
hl.curve("smooth", { type = "bezier", points = { {0.25, 1},    {0.5, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0},       {1, 1} } })
hl.curve("squish", { type = "spring", mass = 1, stiffness = 210, damping = 15 })

hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.2, spring = "squish", style = "popin 70%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.2, bezier = "smooth", style = "popin 80%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4.5, spring = "squish" })
hl.animation({ leaf = "border",        enabled = true, speed = 6,   bezier = "smooth" })
hl.animation({ leaf = "borderangle",   enabled = true, speed = 60,  bezier = "linear", style = "loop" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "smooth" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.5, bezier = "pop",    style = "slide" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,   bezier = "smooth", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4.2, bezier = "pop",    style = "slidefade 12%" })   -- a little bounce; the shell drops the workspace tag (WorkspaceOsd.qml)
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "pop",   style = "slidevert" })

-- orejas: our own plugin (plugin/orejas) — hood ears + stitching on the focused window.
-- Built for this exact Hyprland version; after a Hyprland update rebuild it:
--   make -C ~/Proyectos/gremurin/plugin/orejas && cp ~/Proyectos/gremurin/plugin/orejas/orejas.so ~/.config/gremurin/
-- (with an old build Hyprland just refuses it and shows a notice; nothing breaks)
do
    -- GREMURIN_OREJAS lets the nested preview load a fresh build without touching the live one
    local so = os.getenv("GREMURIN_OREJAS") or (os.getenv("HOME") .. "/.config/gremurin/orejas.so")
    local f = io.open(so, "r")
    if f then f:close(); hl.plugin.load(so) end
end
