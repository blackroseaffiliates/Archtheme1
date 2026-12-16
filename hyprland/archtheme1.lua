-- Archtheme1 integration for Hyprland 0.57+ (Lua).
-- Append a dofile call in your own config; do not replace it.
-- Keep portraits, text, and fullscreen video close to opaque.
hl.config({ general = { col = { active_border = { colors = { "rgba(76b9d3ee)", "rgba(4d96b0ee)" }, angle = 45 } } } })
hl.config({ decoration = { active_opacity = 0.96, inactive_opacity = 0.93, fullscreen_opacity = 0.98 } })
hl.config({ decoration = { blur = { enabled = true, size = 6, passes = 2, vibrancy = 0.1696 } } })
hl.layer_rule({ match = { namespace = "rose-panel-preview" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-controls" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-usage-preview" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-dock-preview" }, blur = true, ignore_alpha = 0.12 })
hl.on("hyprland.start", function ()
  hl.exec_cmd([[env QT_QPA_PLATFORMTHEME=gtk3 XDG_DATA_DIRS="${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/exports/share:/var/lib/flatpak/exports/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" /usr/bin/qs -n -p "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/archtheme1/shell.qml"]])
end)
