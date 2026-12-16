-- Wayland sends minimize requests; Hyprland 0.57 does not provide a native dock.
-- Park by origin workspace so the window stays restorable across shell reloads.
local prefix = "special:archtheme1-minimized-"
hl.on("window.minimize", function(window, minimize)
    local workspace = window.workspace
    if not workspace then return end
    local origin = workspace.name:match("^special:archtheme1%-minimized%-(%d+)$")
    if minimize then
        if origin or window.pinned then return end
        local normal = workspace.id > 0 and workspace or hl.get_active_workspace()
        if not normal or normal.id < 1 then return end
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = prefix .. normal.id, follow = false }))
    elseif origin then
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = tonumber(origin), follow = true }))
    end
end)
