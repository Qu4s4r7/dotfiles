-- ~/.config/revelation/widgets/traffic_lights.lua
local TrafficLights = {}

local function dot(color, hover_color, size, on_click)
    if on_click then
        return Button {
            text = "",
            width = size,
            height = size,
            padding = 0,
            radius = 999,
            color = color,
            hover_color = hover_color or color,
            on_click = on_click,
        }
    end

    return Column {
        width = size,
        height = size,
        radius = 999,
        background = color,
    }
end

function TrafficLights.row(opts)
    opts = opts or {}
    local size = opts.size or 15
    local gap = opts.gap or 8

    local on_close = opts.on_close
        or (opts.window and function() Window.close(opts.window) end)

    return Row {
        width = opts.width or "fill",
        gap = gap,
        align = "center",

        dot(
            opts.close_color or "#ff5f56ff",
            opts.close_hover or "#ff736bff",
            size,
            on_close
        ),
        dot(
            opts.minimize_color or "#ffbd2eff",
            opts.minimize_hover or "#ffd059ff",
            size,
            opts.on_minimize
        ),
        dot(
            opts.maximize_color or "#27c93fff",
            opts.maximize_hover or "#4ce060ff",
            size,
            opts.on_maximize
        ),

        Spacer {},
    }
end

return TrafficLights