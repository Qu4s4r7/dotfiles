local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local border_width = menu_cfg.borderWidth
    or menu_cfg.border_width
    or dock.borderWidth
    or dock.border_width
    or 1

local border_color = menu_cfg.borderColor
    or menu_cfg.border_color
    or dock.borderColor
    or dock.border_color
    or "#ffffff08"

local border_center_color = menu_cfg.borderCenterColor
    or menu_cfg.border_center_color
    or dock.borderCenterColor
    or dock.border_center_color
    or colors.outline
    or "#7fd4ec38"

local scroll_height = menu_cfg.scrollHeight
    or menu_cfg.scroll_height
    or menu_cfg.maxHeight
    or menu_cfg.max_height
    or 420

local function action_button(text, callback, opts)
    opts = opts or {}
    return Button {
        text = text,
        text_align = opts.text_align or "left",
        onClick = callback,

        width = opts.width or "fill",
        height = opts.height or 30,
        padding = opts.padding or 8,
        radius = rounding.small or 8,
        size = opts.size or font_sizes.normal or 14,
        font = font_family,

        color = opts.color or "transparent",
        hover_color = opts.hover_color or colors.accent,
        pressed_color = opts.pressed_color or colors.accent,
        text_color = opts.text_color or colors.text,
    }
end

local function separator()
    return Rectangle {
        width = "fill",
        height = 1,
        color = "#ffffff22",
        margin = {
            top = 2,
            bottom = 2,
            left = 0,
            right = 0,
        },
    }
end

local function section(text)
    return Text {
        text = text,
        width = "fill",
        wrap = true,
        size = font_sizes.small or 12,
        font = font_family,
        color = colors.subtext or "#aaaaaa",
        bold = true,
    }
end

local function urgency_label(urgency)
    if urgency and urgency >= 2 then
        return " !"
    end
    return ""
end

local function notification_card(notif, is_toast)
    local title_text = (notif.appName ~= "" and (notif.appName .. " · ") or "")
        .. (notif.summary ~= "" and notif.summary or "Notification")
        .. urgency_label(notif.urgency)

    local children = {
        Text {
            text = title_text,
            width = "fill",
            wrap = true,
            size = font_sizes.normal or 14,
            font = font_family,
            color = colors.text,
            bold = true,
        },
    }

    if notif.body and notif.body ~= "" then
        table.insert(children, Text {
            text = notif.body,
            width = "fill",
            wrap = true,
            size = font_sizes.small or 12,
            font = font_family,
            color = colors.subtext or "#cccccc",
        })
    end

    table.insert(children, separator())

    local action_items = {}
    if notif.actions and #notif.actions > 0 then
        for _, act in ipairs(notif.actions) do
            table.insert(action_items, action_button(
                "→ " .. act.label,
                function()
                    Notifications.invoke(notif.id, act.key)
                    Notifications.update()
                end,
                {
                    height = 28,
                    padding = 6,
                    size = font_sizes.small or 12,
                }
            ))
        end
    else
        local open_label = is_toast and "Open / Focus" or "Open / Focus App"
        table.insert(action_items, action_button(
            open_label,
            function()
                Notifications.invoke(notif.id, "default")
                Notifications.update()
            end,
            {
                height = 28,
                padding = 6,
                size = font_sizes.small or 12,
            }
        ))
    end

    table.insert(action_items, action_button(
        "Dismiss",
        function()
            Notifications.dismiss(notif.id)
            Notifications.update()
        end,
        {
            height = 28,
            padding = 6,
            size = font_sizes.small or 12,
            color = "#ffffff0a",
        }
    ))

    for _, btn in ipairs(action_items) do
        table.insert(children, btn)
    end

    return Rectangle {
        width = "fill",
        height = "auto",
        color = colors.surface or "#ffffff12",
        radius = rounding.small or 8,
        border_width = border_width,
        border_color = border_color,
        border_center_color = border_center_color,
        padding = 8,

        Column {
            width = "fill",
            height = "auto",
            gap = 6,
            children = children,
        },
    }
end

return {
    name = "notificationMenu",

    window = {
        popup = true,

        layer = "overlay",
        anchor = "top-right",

        attach = "button",

        offset = {
            x = 0,
            y = 0,
        },

        margin = {
            top = 0,
            right = 0,
        },

        close_on_select = false,
        keyboard = true,
    },

    render = function()
        Notifications.markAllRead()
        local state = Notifications

        local scroll_children = {
            section("ACTIVE POPUPS"),
        }

        if not state.toasts or #state.toasts == 0 then
            table.insert(scroll_children, Text {
                text = "No active popups",
                width = "fill",
                wrap = true,
                size = font_sizes.small or 12,
                font = font_family,
                color = colors.subtext or "#aaaaaa",
            })
        else
            for _, notif in ipairs(state.toasts) do
                table.insert(scroll_children, notification_card(notif, true))
            end
        end

        table.insert(scroll_children, separator())
        table.insert(scroll_children, section("HISTORY"))

        if not state.history or #state.history == 0 then
            table.insert(scroll_children, Text {
                text = "No notifications",
                width = "fill",
                wrap = true,
                size = font_sizes.small or 12,
                font = font_family,
                color = colors.subtext or "#aaaaaa",
            })
        else
            for _, notif in ipairs(state.history) do
                table.insert(scroll_children, notification_card(notif, false))
            end
        end

        return Rectangle {
            width = 290,
            height = "auto",
            color = colors.backgroundMenu,
            radius = rounding.small or 8,
            border_width = border_width,
            border_color = border_color,
            border_center_color = border_center_color,
            padding = menu_cfg.padding or 10,

            Column {
                width = "fill",
                height = "auto",
                gap = 8,

                Row {
                    width = "fill",
                    align = "center",
                    justify = "space-between",

                    Text {
                        text = "Notifications (" .. tostring(state.count or 0) .. ")",
                        width = "fill",
                        wrap = true,
                        size = font_sizes.normal or 14,
                        font = font_family,
                        color = colors.text,
                        bold = true,
                    },
                },

                Row {
                    width = "fill",
                    gap = 6,

                    action_button(
                        "Clear Popups",
                        function()
                            Notifications.clearToasts()
                            Notifications.update()
                        end,
                        {
                            height = 28,
                            padding = 6,
                            size = font_sizes.small or 12,
                            color = "#ffffff0d",
                        }
                    ),

                    action_button(
                        "Clear History",
                        function()
                            Notifications.clear()
                            Notifications.update()
                        end,
                        {
                            height = 28,
                            padding = 6,
                            size = font_sizes.small or 12,
                            color = "#ffffff0d",
                        }
                    ),
                },

                separator(),

                ScrollView {
                    id = "notification-menu-scroll",
                    width = "fill",
                    height = scroll_height,
                    radius = rounding.small or 8,

                    Column {
                        width = "fill",
                        height = "auto",
                        gap = 8,
                        children = scroll_children,
                    },
                },
            },
        }
    end,
}