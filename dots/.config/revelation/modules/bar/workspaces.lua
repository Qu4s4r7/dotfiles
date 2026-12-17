-- modules/bar/workspaces.lua

return function()
    local active = Hyprland.activeWorkspace
    local children = {}

    for id = 1, 10 do
        local isActive = active and tonumber(active.id) == id

        table.insert(children, Button {
            height = "fill",
            text = tostring(id),
            radius = config.rounding.full,

            color = isActive and config.colors.accent or "transparent",
            hover_color = "#ffffff20",
            pressed_color = "#ffffff30",
            text_color = "#ffffff",

            onClick = function()
                Hyprland.focusWorkspace(id)
            end,
        })
    end

    return Row {
        height = "fill",
        table.unpack(children)
    }
end