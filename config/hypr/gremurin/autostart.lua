hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.on("hyprland.start", function()
    -- shell first: its «telón» (Curtain.qml) covers the screen on the first frame; the wallpaper
    -- comes a moment later underneath it, so no flash of desktop between the greeter and the hood
    hl.exec_cmd("qs -c gremurin -d")
    hl.exec_cmd("sh -c 'sleep 1; exec " .. GREM_BIN .. "grem-wall restore'")
    if GREM_PREVIEW then return end   -- nested preview: no idle/lock/polkit
    -- clipboard history (bin/grem-clip; the shell's Super+C card reads it)
    hl.exec_cmd("wl-paste --watch " .. GREM_BIN .. "grem-clip store")
    hl.exec_cmd("hypridle -c " .. GREM_DIR .. "hypridle.conf")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
end)
