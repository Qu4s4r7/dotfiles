local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local PASSWORD_ID = "network-password"
local HIDDEN_SSID_ID = "network-hidden-ssid"
local ICON_DIR = "assets/icons/"
local MENU_W = 300
local ROW_W = MENU_W - 16

local selected_ssid = nil
local show_other_networks = true
local show_hidden_form = false
local status_message = ""
local did_initial_scan = false

local function pop_utf8_char(str)
    if not str or str == "" then
        return ""
    end

    local ok, len = pcall(utf8.len, str)
    if ok and len and len > 0 then
        if len == 1 then
            return ""
        end
        local offset = utf8.offset(str, len)
        if offset and offset > 1 then
            return str:sub(1, offset - 1)
        end
    end

    return str:sub(1, -2)
end

local function signal_icon(signal, is_active)
    if is_active then
        return ICON_DIR .. "wifi-full-symbolic.svg"
    end

    local lvl = tonumber(signal) or 0
    if lvl >= 75 then
        return ICON_DIR .. "wifi-level-high-symbolic.svg"
    elseif lvl >= 45 then
        return ICON_DIR .. "wifi-level-medium-symbolic.svg"
    elseif lvl >= 20 then
        return ICON_DIR .. "wifi-level-low-symbolic.svg"
    end

    return ICON_DIR .. "wifi-disconnected-symbolic.svg"
end

local function security_icon(network)
    local has_security = network.security and network.security ~= ""
    if has_security then
        return ICON_DIR .. "lock-symbolic.svg"
    end
    return ICON_DIR .. "unlock-symbolic.svg"
end

local function connect_to_network(network, password)
    local pwd = password
    local is_secured = network.security and network.security ~= ""

    if not network.saved and is_secured and (not pwd or pwd == "") then
        status_message = "Ingresa la contraseña"
        return
    end

    status_message = ""
    local ok, err = pcall(function()
        Network.connect(network.ssid, pwd)
    end)

    if not ok then
        status_message = tostring(err or "Error al conectar")
        return
    end

    selected_ssid = nil
    Input.set(PASSWORD_ID, "")
    Network.update()
end

local function network_row(network, is_known)
    local is_active = network.active == true
    local is_secured = network.security and network.security ~= ""
    local is_expanded = (not is_active) and (selected_ssid == network.ssid)

    local row_btn = Button {
        width = ROW_W,
        height = 36,
        padding = 8,
        radius = rounding.small or 8,
        color = is_expanded and (colors.background or "#262629") or "transparent",
        hover_color = "#ffffff16",
        pressed_color = "#ffffff22",

        onClick = function()
            status_message = ""
            if is_active then
                if Network.disconnect then
                    Network.disconnect()
                    Network.update()
                end
                return
            end

            if selected_ssid == network.ssid then
                selected_ssid = nil
                Input.set(PASSWORD_ID, "")
            else
                selected_ssid = network.ssid
                Input.set(PASSWORD_ID, "")
            end
        end,

        Row {
            width = "fill",
            height = "fill",
            align = "center",
            gap = 10,

            Svg {
                path = signal_icon(network.signal, is_active or is_known),
                width = 18,
                height = 18,
                color = (is_active or is_known)
                    and (colors.accent or "#2b82f6")
                    or (colors.text or "#ffffff"),
            },

            Text {
                text = network.ssid,
                size = font_sizes.normal or 14,
                font = font_family,
                color = colors.text or "#ffffff",
            },

            Spacer {
                width = "fill",
            },

            Svg {
                path = security_icon(network),
                width = 14,
                height = 14,
                color = "#a1a1aa",
            },
        },
    }

    if not is_expanded then
        return row_btn
    end

    local form_items = {}

    if not network.saved and is_secured then
        table.insert(form_items, TextField {
            id = PASSWORD_ID,
            value = Input.get(PASSWORD_ID) or "",
            placeholder = "Contraseña...",
            width = "fill",
            height = 32,
            size = font_sizes.small or 13,
            font = font_family,
            padding = 8,
            radius = rounding.small or 8,
            background = colors.backgroundMenu or colors.background or "#18181b",
            text_color = colors.text or "#ffffff",
        })
    end

    table.insert(form_items, Row {
        width = "fill",
        gap = 6,

        Button {
            text = "Conectar",
            width = "fill",
            height = 28,
            padding = 4,
            radius = rounding.small or 8,
            size = font_sizes.small or 12,
            font = font_family,
            color = colors.accent or "#2b82f6",
            hover_color = colors.accent or "#2b82f6",
            pressed_color = colors.accent or "#2b82f6",
            onClick = function()
                connect_to_network(network, Input.get(PASSWORD_ID))
            end,
        },

        Button {
            text = "Cancelar",
            width = 72,
            height = 28,
            padding = 4,
            radius = rounding.small or 8,
            size = font_sizes.small or 12,
            font = font_family,
            color = "transparent",
            hover_color = "#ffffff18",
            pressed_color = "#ffffff26",
            onClick = function()
                selected_ssid = nil
                status_message = ""
                Input.set(PASSWORD_ID, "")
            end,
        },
    })

    return Column {
        width = ROW_W,
        height = "auto",
        padding = 6,
        radius = rounding.small or 8,
        background = colors.background or "#222225",
        gap = 6,
        row_btn,
        Column {
            width = "fill",
            height = "auto",
            gap = 6,
            table.unpack(form_items),
        },
    }
end

local function divider()
    return Rectangle {
        width = "fill",
        height = 1,
        color = "#ffffff14",
    }
end

local function section_label(label)
    return Text {
        text = label,
        width = "fill",
        size = font_sizes.small or 12,
        font = font_family,
        color = "#8e8e93",
    }
end

local function footer_action(label, callback)
    return Button {
        text = label,
        text_align = "left",
        width = ROW_W,
        height = 36,
        padding = 8,
        radius = rounding.small or 8,
        size = font_sizes.normal or 14,
        font = font_family,
        color = "transparent",
        hover_color = "#ffffff14",
        pressed_color = "#ffffff20",
        onClick = callback,
    }
end

return {
    name = "networkMenu",

    window = {
        popup = true,
        layer = "overlay",
        anchor = "top-right",
        width = MENU_W,
        attach = "button",
        offset = { x = 0, y = 8 },
        margin = { top = 0, right = 0 },
        close_on_select = false,
        keyboard = true,
    },

    on_key = function(key)
        if key == "Escape" then
            if show_hidden_form then
                show_hidden_form = false
                status_message = ""
            elseif selected_ssid then
                selected_ssid = nil
                status_message = ""
                Input.set(PASSWORD_ID, "")
            end
        elseif key == "BackSpace" or key == "Delete" then
            local active_id = show_hidden_form and HIDDEN_SSID_ID or (selected_ssid and PASSWORD_ID or nil)
            if active_id then
                local cur = Input.get(active_id) or ""
                Input.set(active_id, pop_utf8_char(cur))
            end
        end
    end,

    render = function()
        if not did_initial_scan then
            did_initial_scan = true
            pcall(function()
                if Network.scan then
                    Network.scan()
                end
            end)
        end

        local state = Network
        local wifi_on = state.wifiEnabled == true
        local body_children = {}

        -- Red conocida
        table.insert(body_children, section_label("Red conocida"))

        if wifi_on and state.networkName and state.networkName ~= "" then
            table.insert(body_children, network_row({
                ssid = state.networkName,
                signal = state.signalStrength,
                security = state.security,
                active = true,
                saved = true,
            }, true))
        else
            table.insert(body_children, Text {
                text = wifi_on and "Sin conexión" or "Wi-Fi desactivado",
                width = "fill",
                size = font_sizes.small or 12,
                font = font_family,
                color = "#8e8e93",
            })
        end

        table.insert(body_children, divider())

        -- Otras redes
        table.insert(body_children, Button {
            width = ROW_W,
            height = 28,
            padding = 4,
            radius = rounding.small or 6,
            color = "transparent",
            hover_color = "#ffffff10",
            pressed_color = "#ffffff18",
            onClick = function()
                show_other_networks = not show_other_networks
                if show_other_networks and wifi_on and Network.scan then
                    pcall(function()
                        Network.scan()
                    end)
                end
            end,

            Row {
                width = "fill",
                height = "fill",
                align = "center",

                Text {
                    text = "Otras redes",
                    size = font_sizes.small or 12,
                    font = font_family,
                    color = "#8e8e93",
                },

                Spacer {
                    width = "fill",
                },

                Svg {
                    path = show_other_networks
                        and (ICON_DIR .. "chevron-down-symbolic.svg")
                        or (ICON_DIR .. "chevron-up-symbolic.svg"),
                    width = 14,
                    height = 14,
                    color = "#8e8e93",
                },
            },
        })

        if wifi_on and show_other_networks then
            local count = 0
            for _, net in ipairs(state.wifiNetworks or {}) do
                if net.ssid ~= state.networkName then
                    table.insert(body_children, network_row(net, false))
                    count = count + 1
                end
            end

            if count == 0 then
                table.insert(body_children, Text {
                    text = state.wifiScanning and "Buscando redes..." or "No hay otras redes",
                    width = "fill",
                    size = font_sizes.small or 12,
                    font = font_family,
                    color = "#8e8e93",
                })
            end
        end

        if status_message ~= "" then
            table.insert(body_children, Text {
                text = status_message,
                width = "fill",
                size = font_sizes.small or 12,
                font = font_family,
                color = "#f38ba8",
            })
        end

        if show_hidden_form then
            table.insert(body_children, Column {
                width = ROW_W,
                height = "auto",
                padding = 6,
                radius = rounding.small or 8,
                background = colors.background or "#222225",
                gap = 6,

                TextField {
                    id = HIDDEN_SSID_ID,
                    value = Input.get(HIDDEN_SSID_ID) or "",
                    placeholder = "Nombre de red (SSID)...",
                    width = "fill",
                    height = 32,
                    size = font_sizes.small or 13,
                    font = font_family,
                    padding = 8,
                    radius = rounding.small or 8,
                    background = colors.backgroundMenu or colors.background or "#18181b",
                    text_color = colors.text or "#ffffff",
                },

                TextField {
                    id = PASSWORD_ID,
                    value = Input.get(PASSWORD_ID) or "",
                    placeholder = "Contraseña (opcional)...",
                    width = "fill",
                    height = 32,
                    size = font_sizes.small or 13,
                    font = font_family,
                    padding = 8,
                    radius = rounding.small or 8,
                    background = colors.backgroundMenu or colors.background or "#18181b",
                    text_color = colors.text or "#ffffff",
                },

                Row {
                    width = "fill",
                    gap = 6,

                    Button {
                        text = "Conectar",
                        width = "fill",
                        height = 28,
                        padding = 4,
                        radius = rounding.small or 8,
                        size = font_sizes.small or 12,
                        font = font_family,
                        color = colors.accent or "#2b82f6",
                        hover_color = colors.accent or "#2b82f6",
                        pressed_color = colors.accent or "#2b82f6",
                        onClick = function()
                            local ssid = Input.get(HIDDEN_SSID_ID) or ""
                            local pwd = Input.get(PASSWORD_ID) or ""
                            if ssid ~= "" then
                                connect_to_network({
                                    ssid = ssid,
                                    security = (pwd ~= "") and "WPA2" or "",
                                    saved = false,
                                }, pwd)
                                show_hidden_form = false
                                Input.set(HIDDEN_SSID_ID, "")
                            end
                        end,
                    },

                    Button {
                        text = "Cerrar",
                        width = 68,
                        height = 28,
                        padding = 4,
                        radius = rounding.small or 8,
                        size = font_sizes.small or 12,
                        font = font_family,
                        color = "transparent",
                        hover_color = "#ffffff18",
                        pressed_color = "#ffffff26",
                        onClick = function()
                            show_hidden_form = false
                        end,
                    },
                },
            })
        end

        return Column {
            width = MENU_W,
            padding = menu_cfg.padding or 8,
            radius = rounding.large or rounding.medium or 14,
            background = colors.backgroundMenu or colors.background or "#1c1c1e",
            border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock.borderWidth or dock.border_width or 1,
            border_color = menu_cfg.borderColor or menu_cfg.border_color or dock.borderColor or dock.border_color or "#ffffff10",
            border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock.borderCenterColor or dock.border_center_color or colors.outline or "#7fd4ec38",
            gap = 8,

            -- Header: Wi-Fi + Switch
            Row {
                width = ROW_W,
                height = 30,
                padding = 4,
                align = "center",

                Text {
                    text = "Wi-Fi",
                    size = font_sizes.normal or 15,
                    font = font_family,
                    color = colors.text or "#ffffff",
                },

                Spacer {
                    width = "fill",
                },

                Switch {
                    id = "wifi-switch",
                    value = wifi_on,
                    width = 42,
                    height = 22,
                    thumb_padding = 2,
                    active_color = colors.accent or "#2b82f6",
                    inactive_color = "#ffffff2e",
                    thumb_color = "#ffffff",
                    onChange = function(checked)
                        Network.enableWifi(checked)
                        Network.update()
                    end,
                },
            },

            ScrollView {
                id = "network-list-scroll",
                width = ROW_W,
                height = 340,
                padding = 0,

                Column {
                    width = "fill",
                    height = "auto",
                    gap = 6,
                    table.unpack(body_children),
                },
            },

            divider(),

            footer_action("Otra...", function()
                show_hidden_form = not show_hidden_form
                status_message = ""
            end),

            footer_action("Ajustes de Wi-Fi...", function()
                os.execute("nm-connection-editor >/dev/null 2>&1 &")
            end),
        }
    end,
}