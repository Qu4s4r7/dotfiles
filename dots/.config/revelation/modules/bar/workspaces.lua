-- modules/bar/workspaces.lua

local GROUPS = {
    ["eDP-1"] = { start_id = 1, count = 5 },
    ["HDMI-A-1"] = { start_id = 6, count = 5 },
}

local function unpack_list(t)
    if table and table.unpack then
        return table.unpack(t)
    end
    return unpack(t)
end

local function workspace_label(id)
    return tostring(id)
end

local function get_connected_outputs()
    local names = {}
    local monitors = Hyprland and Hyprland.monitors
    if type(monitors) == "table" then
        for _, m in ipairs(monitors) do
            if m and m.name and m.name ~= "" then
                names[m.name] = true
            end
        end
    end
    return names
end

local function has_external_monitor(connected)
    for name in pairs(connected) do
        if name ~= "eDP-1" then
            return true
        end
    end
    return false
end

local function get_active_workspace_id(output)
    local monitors = Hyprland and Hyprland.monitors
    if type(monitors) == "table" and output and output ~= "" then
        for _, m in ipairs(monitors) do
            if m.name == output and m.activeWorkspace and m.activeWorkspace.id ~= nil then
                local id = tonumber(m.activeWorkspace.id)
                if id then
                    return id
                end
            end
        end
    end

    local active = Hyprland and Hyprland.activeWorkspace
    if active and active.id ~= nil then
        return tonumber(active.id)
    end
    return nil
end

return function(output)
    local activeId = get_active_workspace_id(output)
    local connected = get_connected_outputs()
    local dual_monitor = connected["eDP-1"] and has_external_monitor(connected)

    local group
    if dual_monitor and output and GROUPS[output] then
        group = GROUPS[output]
    else
        group = { start_id = 1, count = 10 }
    end

    local accent = (config and config.colors and config.colors.accent) or "#7FD4EC"
    local radius = (config and config.rounding and config.rounding.full) or 999

    local children = {}

    for i = 0, group.count - 1 do
        local id = group.start_id + i
        local isActive = (activeId == id)

        table.insert(children, Button {
            height = "fill",
            text = workspace_label(id),
            radius = radius,

            color = isActive and accent or "transparent",
            hover_color = "#ffffff20",
            pressed_color = "#ffffff30",
            text_color = "#ffffff",

            on_click = function()
                Hyprland.focusWorkspace(id)
            end,
        })
    end

    return Row {
        height = "fill",
        align = "center",
        gap = 4,
        unpack_list(children),
    }
end