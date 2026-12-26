-- ~/.config/revelation/widgets/dock_item.lua
local DockItem = {}

local function cfg_colors()
    return (config and config.colors) or {}
end

local function cfg_rounding()
    return (config and config.rounding) or {}
end

function DockItem.separator(opts)
    opts = opts or {}
    local colors = cfg_colors()
    return Rectangle {
        width = opts.width or 2,
        height = opts.height or "80%",
        color = opts.color or colors.outline or "#7f7f7f",
    }
end

function DockItem.slot(opts)
    opts = opts or {}
    local rounding = cfg_rounding()
    return Button {
        width = opts.size,
        height = opts.size,
        padding = 0,
        color = "transparent",
        hover_color = "transparent",
        pressed_color = "transparent",
        radius = opts.radius or rounding.verylarge or rounding.large or 16,
        dragIndex = opts.dragIndex,
        tooltip = opts.tooltip,
        command = opts.command,
        onClick = opts.onClick,
        onRightClick = opts.onRightClick,
        opts.child,
    }
end

function DockItem.running_dot(active, size)
    local colors = cfg_colors()
    local rounding = cfg_rounding()
    return Row {
        position = "absolute",
        bottom = "0",
        left = "0%",
        width = "fill",
        height = "10",
        justify = "center",
        align = "end",

        Rectangle {
            width = size or 5,
            height = size or 5,
            radius = rounding.verylarge or rounding.large or 16,
            color = active and (colors.accent or "#7fd4ec") or "transparent",
        },
    }
end

return DockItem