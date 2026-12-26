-- modules/bar/init.lua
local Widgets = require("widgets")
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

    render = function(output)
        local out = output or Output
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

                BarButton.icon {
                    icon = "revelation-symbolic",
                    menu = "info-menu",
                },

                App(),
            },

            -- CENTRO
            Row {
                width = "34%",
                height = "fill",
                align = "center",
                justify = "center",

                Workspaces(out),
            },

            -- DERECHA
            Row {
                width = "33%",
                height = "fill",
                align = "center",
                justify = "end",
                gap = config.bar.gap,

                BarButton.icon {
                    icon = "chevrons-down-symbolic",
                    menu = "toolMenu",
                },

                BarButton.icon {
                    icon = "bluetooth-symbolic",
                    menu = "bluetoothMenu",
                },

                BarButton.icon {
                    icon = "wifi-full-symbolic",
                    menu = "networkMenu",
                },

                BatteryWidget(),

                BarButton.icon {
                    icon = "control-center-symbolic",
                    menu = "control-center",
                },

                BarButton.text {
                    text = datetime_label,
                    menu = "notificationMenu",
                },
            },
        }
    end,
}