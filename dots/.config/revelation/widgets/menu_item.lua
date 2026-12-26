local MenuWidget = {}

local function icon_path(name, icon_dir)
    if not name or name == "" then return nil end
    if name:find("^/") or name:find("%.svg$") then return name end
    return (icon_dir or "assets/icons/") .. name .. ".svg"
end

function MenuWidget.item(opts)
    local colors = (config and config.colors) or {}
    local rounding = (config and config.rounding) or {}
    local font_cfg = (config and config.font) or {}
    local font_sizes = font_cfg.pixelSize or {}
    local font_family = font_cfg.family and font_cfg.family.main or nil

    local resolved_icon = icon_path(opts.icon, opts.icon_dir)
    local children = {}

    if resolved_icon then
        table.insert(children, Svg {
            path = resolved_icon,
            width = opts.icon_size or 16,
            height = opts.icon_size or 16,
            color = colors.text or "#ffffff",
        })
    end

    table.insert(children, Text {
        text = opts.text or "",
        size = font_sizes.normal or 14,
        font = font_family,
        color = colors.text or "#ffffff",
    })

    local action = opts.action
    local cmd, on_click_fn = nil, nil
    if type(action) == "table" then
        cmd = action.command
        on_click_fn = action.on_click
    elseif type(action) == "function" then
        on_click_fn = action
    else
        cmd = action
    end

    return Button {
        command = cmd,
        on_click = on_click_fn,
        width = opts.width,
        height = opts.height or 30,
        padding = opts.padding or 8,
        radius = rounding.small or 8,
        color = "transparent",
        hover_color = colors.accent or "#7fd4ec",
        pressed_color = colors.accent or "#7fd4ec",
        Row {
            width = "fill",
            height = "fill",
            align = "center",
            gap = 8,
            table.unpack(children),
        },
    }
end

function MenuWidget.divider(margin)
    return Rectangle {
        width = "fill",
        height = 1,
        color = "#ffffff22",
        margin = margin or 8,
    }
end

return MenuWidget