-- Window + layer rules.

hl.window_rule({ name = "grem-suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- small floating helpers (nmtui, calendar, pickers…)
hl.window_rule({
    name  = "grem-float-helpers",
    match = { class = "^(gremurin-float|pavucontrol|org.pulseaudio.pavucontrol|nm-connection-editor|blueman-manager|xdg-desktop-portal-gtk|zenity)$" },
    float = true,
    size  = "820 560",
    center = true,
})
hl.window_rule({ name = "grem-pip", match = { title = "^(Picture-in-Picture|Picture in picture)$" }, float = true, pin = true })

-- the clock's little calendar
hl.window_rule({ name = "grem-cal", match = { class = "^gremurin-cal$" }, float = true, size = "330 250", move = "monitor_w/2-165 56" })

-- shell layers
hl.layer_rule({ name = "grem-bar",    match = { namespace = "^gremurin-bar$" },    animation = "slide top" })
hl.layer_rule({ name = "grem-notifs", match = { namespace = "^gremurin-notifs$" }, animation = "slide right" })
hl.layer_rule({ name = "grem-center", match = { namespace = "^gremurin-center$" }, animation = "slide right" })
hl.layer_rule({ name = "grem-osd",    match = { namespace = "^gremurin-osd$" },    animation = "slide bottom" })
hl.layer_rule({ name = "grem-power",  match = { namespace = "^gremurin-power$" },  animation = "fade", blur = true })
hl.layer_rule({ name = "grem-keys",   match = { namespace = "^gremurin-keys$" },   animation = "popin 90%", blur = true })
hl.layer_rule({ name = "grem-rofi",   match = { namespace = "^rofi$" },            animation = "popin 85%" })
-- the «telón» (Curtain.qml) animates itself; no compositor fade on top
hl.layer_rule({ name = "grem-telon",  match = { namespace = "^gremurin-(ws)?telon$" },  no_anim = true })
