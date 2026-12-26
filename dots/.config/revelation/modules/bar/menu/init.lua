-- modules/bar/menu/init.lua
local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}

local MENU_W = 500
local PAD = menu_cfg.padding or 8
local ROW_W = MENU_W - (PAD * 2)

local function menu_item(icon, text, action)
    return MenuWidget.item {
        icon = icon,
        text = text,
        action = action,
        width = ROW_W,
        padding = PAD,
    }
end

return {
    name = "info-menu",

    window = {
        popup = true,
        layer = "overlay",
        anchor = "top-left",
        attach = "button",
        offset = { x = -2, y = 8 },
        margin = { top = 0, left = 0 },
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

            menu_item("revelation-symbolic", "About This PC", {
                on_click = function() Window.open("about") end,
            }),

            MenuWidget.divider(PAD),

            menu_item("settings-symbolic", "System Settings", {
                on_click = function() Window.open("settings") end,
            }),

            MenuWidget.divider(PAD),

            menu_item("sleep-symbolic", "Sleep", "systemctl suspend"),
            menu_item("hibernate-symbolic", "Hibernate", "systemctl hibernate"),
            menu_item("restart-symbolic", "Restart", "systemctl reboot"),
            menu_item("power-symbolic", "Shut Down...", "systemctl poweroff"),

            MenuWidget.divider(PAD),

            menu_item("lock-symbolic", "Lock Screen", {
                on_click = function()
                    Menu.close()
                    if Lock and Lock.lock then
                        Lock.lock()
                    else
                        Window.open("lock")
                    end
                end,
            }),
            menu_item("logout-symbolic", "Log Out Christian", "hyprctl dispatch exit"),
        }
    end,
}