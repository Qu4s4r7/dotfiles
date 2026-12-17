-- modules/bar/toolMenu/init.lua

local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local ICON_DIR = "assets/icons/"
local MENU_W = 300
local ROW_W = MENU_W - ((menu_cfg.padding or 8) * 2)

local function icon_path(name)
    if not name or name == "" then
        return nil
    end
    if name:find("^/") or name:find("%.svg$") then
        return name
    end
    return ICON_DIR .. name .. ".svg"
end

local function item(icon, text, command)
    local resolved_icon = icon_path(icon)
    local children = {}

    if resolved_icon then
        table.insert(children, Svg {
            path = resolved_icon,
            width = 16,
            height = 16,
            color = colors.text or "#ffffff",
        })
    end

    table.insert(children, Text {
        text = text,
        size = font_sizes.normal or 14,
        font = font_family,
        color = colors.text or "#ffffff",
    })

    return Button {
        command = command,

        width = ROW_W,
        height = 30,
        padding = 8,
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

local function divider()
    return Rectangle {
        width = "fill",
        height = 1,
        color = "#ffffff22",
        margin = menu_cfg.padding,
    }
end

return {
    name = "toolMenu",

    window = {
        popup = true,
        layer = "overlay",
        anchor = "top-right",

        attach = "button",
        offset = {
            x = 0,
            y = 8,
        },

        margin = {
            top = 0,
            left = 0,
        },

        close_on_select = true,
        keyboard = true,
    },

    render = function()
        return Column {
            width = MENU_W,
            padding = menu_cfg.padding or 8,
            radius = rounding.small or 12,
            background = colors.backgroundMenu or colors.background or "#121214",
            border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock.borderWidth or dock.border_width or 1,
            border_color = menu_cfg.borderColor or menu_cfg.border_color or dock.borderColor or dock.border_color or "#ffffff08",
            border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock.borderCenterColor or dock.border_center_color or colors.outline or "#7fd4ec38",
            gap = 4,

            item("picker-symbolic", "Color Picker", "hyprpicker -a"),

            divider(),

            item("camera-fullscreen-symbolic", "Capture Entire Screen", "sh -c 'mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/shot-$(date +%F_%H-%M-%S).png'"),
            item("camera-window-symbolic", "Capture Selected Window", "kitty"),
            item("camera-region-symbolic", "Capture Selected Portion", "sh -c 'mkdir -p ~/Pictures/Screenshots && grim -g \"$(slurp)\" ~/Pictures/Screenshots/shot-$(date +%F_%H-%M-%S).png'"),
            item("record-screen-symbolic", "Record Entire Screen", "kitty"),
            item("record-window-symbolic", "Record Selected Window", "kitty"),
            item("record-region-symbolic", "Record Selected Portion", "kitty"),

            divider(),

            item("reload-symbolic", "Reload Revelation / Compositor", "sh -c 'hyprctl reload'"),

            divider(),

            item("monitor-symbolic", "System Monitor", "foot --app-id=foot-btop btop"),
            item("clipboard-symbolic", "Clipboard History", "kitty"),
        }
    end,
}