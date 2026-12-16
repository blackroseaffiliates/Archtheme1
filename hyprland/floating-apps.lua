-- File manager and utility terminal start side by side; other apps still tile.
hl.window_rule({
    name = "archtheme1-float-kitty",
    match = { class = [[^(kitty|net\.kovidgoyal\.kitty)$]] },
    float = true,
    size = { "monitor_w * 0.46", "monitor_h * 0.67" },
    move = { "monitor_w * 0.03", "monitor_h * 0.14" },
})
hl.window_rule({
    name = "archtheme1-float-file-manager",
    match = { class = [[^(Nautilus|nautilus|org\.gnome\.[Nn]autilus|Thunar|thunar|org\.xfce\.thunar)$]] },
    float = true,
    size = { "monitor_w * 0.46", "monitor_h * 0.67" },
    move = { "monitor_w * 0.51", "monitor_h * 0.14" },
})
