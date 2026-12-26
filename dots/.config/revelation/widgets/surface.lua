-- ~/.config/revelation/widgets/surface.lua
local Surface = {}

local ICON_DIR = "assets/icons/"

function Surface.icon_path(name)
    if not name or name == "" then
        return nil
    end
    if name:find("^/") or name:find("%.svg$") then
        return name
    end
    return ICON_DIR .. name .. ".svg"
end

function Surface.svg(name, size, color)
    local path = Surface.icon_path(name)
    if not path then
        return nil
    end
    local colors = (config and config.colors) or {}
    return Svg {
        path = path,
        width = size or 16,
        height = size or 16,
        color = color or colors.text or "#ffffff",
    }
end

function Surface.glass(opts)
    opts = opts or {}
    local colors = (config and config.colors) or {}
    local menu_cfg = (config and config.menu) or {}
    local dock_cfg = (config and config.dock) or {}
    local radius = opts.radius or 20

    return Rectangle {
        width = opts.width or "fill",
        height = opts.height or "auto",
        radius = radius,
        background = opts.background or colors.backgroundMenu or "#ffffff1c",
        border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock_cfg.borderWidth or dock_cfg.border_width or 1,
        border_color = menu_cfg.borderColor or menu_cfg.border_color or dock_cfg.borderColor or dock_cfg.border_color or "#ffffff26",
        border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock_cfg.borderCenterColor or dock_cfg.border_center_color or colors.outline or "#ffffff66",
        padding = opts.padding or 12,
        opts.child,
    }
end

return Surface