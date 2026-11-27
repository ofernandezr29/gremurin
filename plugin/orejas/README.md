# orejas

gremurin's own Hyprland plugin: the focused window wears Gigi's hood — two cat ears (cream, pink inside,
ink outline, hard orange shadow) poke up from its top border, and a dashed stitch runs along the border.
Nothing on fullscreen windows or windows narrower than 180 px.

    make                                   # needs the Hyprland headers (pacman's hyprland package has them)
    cp orejas.so ~/.config/gremurin/       # look.lua loads it if it's there (hl.plugin.load)
    hyprctl plugin load ~/.config/gremurin/orejas.so     # or load it now by hand

After every Hyprland update rebuild + copy (an outdated build is refused with a notification, it never loads).
To turn it off: `hyprctl plugin unload ~/.config/gremurin/orejas.so` and delete the .so.
