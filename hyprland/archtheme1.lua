-- Archtheme1 integration for Hyprland 0.57+ (Lua).
-- Append a dofile call in your own config; do not replace it.
hl.config({ decoration = { blur = { enabled = true, size = 6, passes = 2, vibrancy = 0.1696 } } })
hl.layer_rule({ match = { namespace = "rose-panel-preview" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-controls" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-usage-preview" }, blur = true, ignore_alpha = 0.12 })
hl.layer_rule({ match = { namespace = "rose-dock-preview" }, blur = true, ignore_alpha = 0.12 })
hl.on("hyprland.start", function ()
  hl.exec_cmd([[/usr/bin/qs -n -p "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/archtheme1/shell.qml"]])
end)
