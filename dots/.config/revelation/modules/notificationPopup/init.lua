local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local function toastCard(notif)
    local title = (notif.appName ~= "" and (notif.appName .. " · ") or "")
        .. (notif.summary ~= "" and notif.summary or "Notificación")

    local card_children = {
        Row {
            width = "fill",
            align = "center",
            gap = 8,

            Text {
                text = title,
                width = "fill",
                wrap = true,
                size = font_sizes.normal or 14,
                font = font_family,
                color = colors.text,
                bold = true,
            },

            Button {
                text = "×",
                width = 24,
                height = 24,
                padding = 0,
                radius = rounding.small or 8,
                size = font_sizes.normal or 14,
                font = font_family,
                color = "transparent",
                hover_color = colors.accent,
                pressed_color = colors.accent,
                text_color = colors.text,
                on_click = function()
                    Notifications.dismiss(notif.id)
                    Notifications.update()
                    if (Notifications.toastCount or 0) == 0 then
                        Window.close("notificationsPopup")
                    end
                end,
            },
        },
    }

    if notif.body and notif.body ~= "" then
        table.insert(card_children, Text {
            text = notif.body,
            width = "fill",
            wrap = true,
            size = font_sizes.small or 12,
            font = font_family,
            color = colors.text,
        })
    end

    local action_buttons = {}
    if notif.actions and #notif.actions > 0 then
        for _, act in ipairs(notif.actions) do
            table.insert(action_buttons, Button {
                text = act.label,
                height = 28,
                padding = 6,
                radius = rounding.small or 8,
                size = font_sizes.small or 12,
                font = font_family,
                color = "transparent",
                hover_color = colors.accent,
                pressed_color = colors.accent,
                text_color = colors.text,
                on_click = function()
                    Notifications.invoke(notif.id, act.key)
                    Notifications.update()
                    if (Notifications.toastCount or 0) == 0 then
                        Window.close("notificationsPopup")
                    end
                end,
            })
        end
    else
        table.insert(action_buttons, Button {
            text = "Abrir",
            height = 28,
            padding = 6,
            radius = rounding.small or 8,
            size = font_sizes.small or 12,
            font = font_family,
            color = "transparent",
            hover_color = colors.accent,
            pressed_color = colors.accent,
            text_color = colors.text,
            on_click = function()
                Notifications.invoke(notif.id, "default")
                Notifications.update()
                if (Notifications.toastCount or 0) == 0 then
                    Window.close("notificationsPopup")
                end
            end,
        })
    end

    table.insert(card_children, Rectangle {
        width = "fill",
        height = 1,
        color = "#ffffff22",
        margin = menu_cfg.padding or 6,
    })

    table.insert(card_children, Row {
        width = "fill",
        gap = 6,
        justify = "end",
        children = action_buttons,
    })

    return Rectangle {
        width = "fill",
        height = "auto",
        color = colors.backgroundMenu,
        radius = rounding.small or 8,
        border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock.borderWidth or dock.border_width or 1,
        border_color = menu_cfg.borderColor or menu_cfg.border_color or dock.borderColor or dock.border_color or "#ffffff08",
        border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock.borderCenterColor or dock.border_center_color or colors.outline or "#7fd4ec38",
        padding = menu_cfg.padding or 10,

        Column {
            width = "fill",
            height = "auto",
            gap = 6,
            children = card_children,
        },
    }
end

return {
    name = "notificationsPopup",

    window = {
        layer = "top",
        anchor = "top-right",
        width = 340,
        height = 420,
        exclusive = false,
        interactive = true,
        live = true,
    },

    on_key = function(key)
        if key == "Escape" then
            Notifications.clearToasts()
            Window.close("notificationsPopup")
        end
    end,

    render = function()
        local toasts = Notifications.toasts or {}
        local items = {}

        for _, notif in ipairs(toasts) do
            table.insert(items, toastCard(notif))
        end

        return Row {
            width = "fill",
            height = "fill",
            padding = 10,

            Column {
                width = "fill",
                height = "fill",
                gap = 8,
                children = items,
            },
        }
    end,
}