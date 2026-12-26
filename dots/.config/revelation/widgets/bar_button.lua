-- ~/.config/revelation/widgets/bar_button.lua
local BarButton = {}

local function cfg_colors()
    local c = (config and config.colors) or {}
    return {
        accent = c.accent or "#7FD4EC",
        text = c.text or "#ffffff",
    }
end

local function cfg_bar()
    local b = (config and config.bar) or {}
    return {
        height = b.height or 32,
        padding = b.padding or 8,
    }
end

local function cfg_icon_size()
    return (config and config.icon and config.icon.size) or 16
end

local function cfg_radius_small()
    return (config and config.rounding and config.rounding.small) or 6
end

function BarButton.icon(opts)
    opts = opts or {}
    local colors = cfg_colors()
    local menu_name = opts.menu
    local on_click = opts.on_click
        or (menu_name and function()
            Menu.toggle(menu_name)
        end)

    return Button {
        width = opts.width or 40,
        height = opts.height or "fill",
        icon = opts.icon,
        icon_size = opts.icon_size or cfg_icon_size(),
        on_click = on_click,
        on_right_click = opts.on_right_click,
        tooltip = opts.tooltip,
        color = opts.color or "transparent",
        hover_color = opts.hover_color or colors.accent,
        pressed_color = opts.pressed_color or colors.accent,
        radius = opts.radius or cfg_radius_small(),
    }
end

function BarButton.text(opts)
    opts = opts or {}
    local colors = cfg_colors()
    local font_cfg = (config and config.font) or {}
    local pixel_size = (font_cfg.pixelSize and font_cfg.pixelSize.normal) or 13
    local menu_name = opts.menu
    local on_click = opts.on_click
        or (menu_name and function()
            Menu.toggle(menu_name)
        end)

    return Button {
        width = opts.width,
        height = opts.height or "fill",
        padding = opts.padding or 0,
        on_click = on_click,
        on_right_click = opts.on_right_click,
        tooltip = opts.tooltip,
        color = opts.color or "transparent",
        hover_color = opts.hover_color or colors.accent,
        pressed_color = opts.pressed_color or colors.accent,
        radius = opts.radius or cfg_radius_small(),

        Row {
            height = "fill",
            align = "center",
            padding = {
                left = opts.text_padding or 6,
                right = opts.text_padding or 6,
            },

            Text {
                text = opts.text or "",
                font = opts.font or (font_cfg.family and font_cfg.family.main) or "Inter",
                size = opts.size or pixel_size,
                color = opts.text_color or colors.text,
                bold = opts.bold ~= false,
            },
        },
    }
end

return BarButton