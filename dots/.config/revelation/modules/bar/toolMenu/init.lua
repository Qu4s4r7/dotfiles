-- modules/bar/toolMenu/init.lua
local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}

local MENU_W = 300
local PAD = menu_cfg.padding or 8
local ROW_W = MENU_W - (PAD * 2)

local function tool_item(icon, text, command)
    return MenuWidget.item {
        icon = icon,
        text = text,
        action = command,
        width = ROW_W,
        padding = PAD,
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
            padding = PAD,
            radius = rounding.small or 12,
            background = colors.backgroundMenu or colors.background or "#121214",
            border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock.borderWidth or dock.border_width or 1,
            border_color = menu_cfg.borderColor or menu_cfg.border_color or dock.borderColor or dock.border_color or "#ffffff08",
            border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock.borderCenterColor or dock.border_center_color or colors.outline or "#7fd4ec38",
            gap = 4,

            tool_item("picker-symbolic", "Color Picker", "hyprpicker -a"),

            MenuWidget.divider(PAD),

            tool_item("camera-fullscreen-symbolic", "Capture Entire Screen", "sh -c 'mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/shot-$(date +%F_%H-%M-%S).png'"),
            tool_item("camera-window-symbolic", "Capture Selected Window", "kitty"),
            tool_item("camera-region-symbolic", "Capture Selected Portion", "sh -c 'mkdir -p ~/Pictures/Screenshots && grim -g \"$(slurp)\" ~/Pictures/Screenshots/shot-$(date +%F_%H-%M-%S).png'"),
            tool_item("record-screen-symbolic", "Record Entire Screen", "kitty"),
            tool_item("record-window-symbolic", "Record Selected Window", "kitty"),
            tool_item("record-region-symbolic", "Record Selected Portion", "kitty"),

            MenuWidget.divider(PAD),

            tool_item("reload-symbolic", "Reload Revelation / Compositor", "sh -c 'hyprctl reload'"),

            MenuWidget.divider(PAD),

            tool_item("monitor-symbolic", "System Monitor", "foot --app-id=foot-btop btop"),
            tool_item("clipboard-symbolic", "Clipboard History", "kitty"),
        }
    end,
}