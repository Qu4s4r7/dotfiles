-- modules/bar/init.lua

local Workspaces = require("modules.bar.workspaces")
local App = require("modules.bar.app")
local BatteryWidget = require("modules.bar.battery")

return {
    name = "bar",

    window = {
        layer = "top",
        anchor = "top",

        width = 0,
        height = config.bar.height,

        exclusive = true,
        interactive = true,
    },

    render = function()
        local datetime_label = os.date("%a %b %d %I:%M %p")
        return Row {
            width = "fill",
            height = "fill",

            margin = {
                left = config.bar.margin,
                right = config.bar.margin,
            },
            padding = {
                left = config.bar.padding,
                right = config.bar.padding,
            },

            background = config.colors.background,
            radius = config.bar.radius,

            -- IZQUIERDA
            Row {
                width = "33%",
                height = "fill",
                align = "center",
                justify = "start",
                gap = config.bar.gap,

                Button {
                    width = 40,
                    height = "fill",
                    icon = "arch-symbolic",
                    icon_size = config.icon.size,

                    on_click = function()
                        Menu.toggle("info-menu")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,
                },

                App(),
            },

            -- CENTRO
            Row {
                width = "34%",
                height = "fill",
                align = "center",
                justify = "center",

                Workspaces(),
            },

            -- DERECHA
            Row {
                width = "33%",
                height = "fill",
                align = "center",
                justify = "end",
                gap = config.bar.gap,

                Button {
                    width = 40,
                    height = "fill",
                    icon = "chevrons-down-symbolic",
                    icon_size = config.icon.size,
                    
                    on_click = function()
                        Menu.toggle("toolMenu")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,
                },

                Button {
                    width = 40,
                    height = "fill",
                    icon = "bluetooth-symbolic",
                    icon_size = config.icon.size,

                    on_click = function()
                        Menu.toggle("bluetoothMenu")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,
                },

                Button {
                    width = 40,
                    height = "fill",
                    icon = "wifi-full-symbolic",
                    icon_size = config.icon.size,

                    on_click = function()
                        Menu.toggle("networkMenu")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,
                },

                BatteryWidget(),

                Button {
                    width = 40,
                    height = "fill",
                    icon = "control-center-symbolic",
                    icon_size = config.icon.size,

                    on_click = function()
                        Menu.toggle("control-center")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,
                },

                Button {
                    height = "fill",
                    padding = 0,

                    on_click = function()
                        Menu.toggle("notificationMenu")
                    end,

                    color = "transparent",
                    hover_color = config.colors.accent,
                    pressed_color = config.colors.accent,
                    radius = config.rounding.small,

                    Row {
                        height = "fill",
                        align = "center",

                        Text {
                            text = datetime_label,
                            font = "Inter",
                            size = config.font.pixelSize.normal,
                            color = config.colors.text,
                            bold = true,
                        },
                    },
                },
            },
        }
    end,
}