-- modules/settings/wifi.lua
local M = {}

local PASSWORD_ID = "settings-wifi-password"
local HIDDEN_SSID_ID = "settings-wifi-hidden-ssid"
local ICON_DIR = "assets/icons/"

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
    if network.security and network.security ~= "" then
        return ICON_DIR .. "lock-symbolic.svg"
    end
    return ICON_DIR .. "unlock-symbolic.svg"
end

local function safe_network_update()
    pcall(function()
        if Network and Network.update then
            Network.update()
        end
    end)
end

local function safe_network_scan()
    pcall(function()
        if Network and Network.scan then
            Network.scan()
        end
    end)
end

local function connect_to_network(network, password)
    local is_secured = network.security and network.security ~= ""
    if not network.saved and is_secured and (not password or password == "") then
        status_message = "Ingresa la contraseña"
        return
    end

    status_message = ""
    local ok, err = pcall(function()
        Network.connect(network.ssid, password)
    end)

    if not ok then
        status_message = tostring(err or "Error al conectar")
        return
    end

    selected_ssid = nil
    Input.set(PASSWORD_ID, "")
    safe_network_update()
end

function M.on_key(key)
    if key == "Escape" then
        if show_hidden_form then
            show_hidden_form = false
            status_message = ""
            return true
        elseif selected_ssid then
            selected_ssid = nil
            status_message = ""
            Input.set(PASSWORD_ID, "")
            return true
        end
    elseif key == "BackSpace" or key == "Delete" then
        local active_id = show_hidden_form and HIDDEN_SSID_ID or (selected_ssid and PASSWORD_ID or nil)
        if active_id then
            local cur = Input.get(active_id) or ""
            Input.set(active_id, pop_utf8_char(cur))
            return true
        end
    end
    return false
end

local function network_row(network, is_known, ctx)
    local colors = ctx.colors
    local rounding = ctx.rounding
    local font_sizes = ctx.font_sizes
    local font_family = ctx.font_family
    local accent = ctx.accent

    local is_active = network.active == true
    local is_secured = network.security and network.security ~= ""
    local is_expanded = (not is_active) and (selected_ssid == network.ssid)

    local row_btn = Button {
        width = "fill",
        height = 40,
        padding = 10,
        radius = rounding.small or 8,
        color = is_expanded and "#ffffff14" or "transparent",
        hover_color = "#ffffff16",
        pressed_color = "#ffffff22",
        onClick = function()
            status_message = ""
            if is_active then
                if Network and Network.disconnect then
                    pcall(Network.disconnect)
                    safe_network_update()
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
                color = (is_active or is_known) and accent or (colors.text or "#f5f5f7"),
            },
            Text {
                text = network.ssid,
                size = font_sizes.normal or 14,
                font = font_family,
                color = colors.text or "#f5f5f7",
            },
            Spacer { width = "fill" },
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
            height = 34,
            size = font_sizes.small or 13,
            font = font_family,
            padding = 8,
            radius = rounding.small or 8,
            background = "#1a1a1cff",
            text_color = colors.text or "#f5f5f7",
        })
    end

    table.insert(form_items, Row {
        width = "fill",
        gap = 8,
        Button {
            text = "Conectar",
            width = "fill",
            height = 30,
            padding = 4,
            radius = rounding.small or 8,
            size = font_sizes.small or 12,
            font = font_family,
            color = accent,
            hover_color = accent,
            pressed_color = accent,
            onClick = function()
                connect_to_network(network, Input.get(PASSWORD_ID))
            end,
        },
        Button {
            text = "Cancelar",
            width = 84,
            height = 30,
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
        width = "fill",
        height = "auto",
        padding = 8,
        radius = rounding.small or 8,
        background = "#222225e6",
        gap = 8,
        row_btn,
        Column {
            width = "fill",
            height = "auto",
            gap = 6,
            table.unpack(form_items),
        },
    }
end

function M.render(ctx)
    local colors = ctx.colors
    local rounding = ctx.rounding
    local font_sizes = ctx.font_sizes
    local font_family = ctx.font_family
    local accent = ctx.accent
    local UI = ctx.UI

    if not did_initial_scan then
        did_initial_scan = true
        safe_network_scan()
    end

    local state = Network or {}
    local wifi_on = state.wifiEnabled == true

    -- Tarjeta 1: Interruptor principal + red conocida
    local known_rows = {
        Row {
            width = "fill",
            height = 44,
            padding = { top = 0, bottom = 0, left = 14, right = 14 },
            align = "center",
            justify = "space-between",
            Text {
                text = "Wi-Fi",
                size = font_sizes.normal or 14,
                font = font_family,
                color = "#f5f5f7ff",
            },
            Switch {
                id = "settings-wifi-switch",
                value = wifi_on,
                width = 42,
                height = 22,
                thumb_padding = 2,
                active_color = accent,
                inactive_color = "#ffffff2e",
                thumb_color = "#ffffff",
                onChange = function(checked)
                    if Network and Network.enableWifi then
                        pcall(Network.enableWifi, checked)
                        safe_network_update()
                    end
                end,
            },
        },
    }

    if wifi_on and state.networkName and state.networkName ~= "" then
        table.insert(known_rows, network_row({
            ssid = state.networkName,
            signal = state.signalStrength,
            security = state.security,
            active = true,
            saved = true,
        }, true, ctx))
    else
        table.insert(known_rows, UI.info("Red actual", wifi_on and "Sin conexión" or "Wi-Fi desactivado"))
    end

    -- Tarjeta 2: Otras redes
    local other_rows = {
        Button {
            width = "fill",
            height = 40,
            padding = { top = 0, bottom = 0, left = 14, right = 14 },
            radius = 0,
            color = "transparent",
            hover_color = "#ffffff10",
            onClick = function()
                show_other_networks = not show_other_networks
                if show_other_networks and wifi_on then
                    safe_network_scan()
                end
            end,
            Row {
                width = "fill",
                height = "fill",
                align = "center",
                Text {
                    text = "Otras redes",
                    size = 13,
                    font = font_family,
                    color = "#f5f5f7ff",
                },
                Spacer { width = "fill" },
                Svg {
                    path = show_other_networks
                        and (ICON_DIR .. "chevron-down-symbolic.svg")
                        or (ICON_DIR .. "chevron-up-symbolic.svg"),
                    width = 14,
                    height = 14,
                    color = "#8e8e93",
                },
            },
        },
    }

    if wifi_on and show_other_networks then
        local count = 0
        for _, net in ipairs(state.wifiNetworks or {}) do
            if net.ssid ~= state.networkName then
                table.insert(other_rows, network_row(net, false, ctx))
                count = count + 1
            end
        end
        if count == 0 then
            table.insert(other_rows, UI.info("Estado", state.wifiScanning and "Buscando redes..." or "No hay otras redes"))
        end
    end

    local blocks = {
        UI.card(known_rows),
        UI.card(other_rows),
    }

    if status_message ~= "" then
        table.insert(blocks, Text {
            text = status_message,
            size = 12,
            color = "#f38ba8ff",
        })
    end

    if show_hidden_form then
        local hidden_rows = {
            UI.field("SSID", HIDDEN_SSID_ID, "Nombre de red oculta...", Input.get(HIDDEN_SSID_ID) or ""),
            UI.field("Contraseña", PASSWORD_ID, "Opcional...", Input.get(PASSWORD_ID) or ""),
            Row {
                width = "fill",
                padding = { top = 8, bottom = 8, left = 14, right = 14 },
                gap = 8,
                Button {
                    text = "Conectar",
                    height = 30,
                    padding = 8,
                    radius = 8,
                    color = accent,
                    text_color = "#ffffffff",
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
                    height = 30,
                    padding = 8,
                    radius = 8,
                    color = "#ffffff14",
                    text_color = "#f5f5f7ff",
                    onClick = function()
                        show_hidden_form = false
                        status_message = ""
                    end,
                },
            },
        }
        table.insert(blocks, UI.card(hidden_rows))
    end

    table.insert(blocks, UI.card({
        Button {
            width = "fill",
            height = 42,
            padding = { top = 0, bottom = 0, left = 14, right = 14 },
            radius = 0,
            text_align = "left",
            color = "transparent",
            hover_color = "#ffffff10",
            onClick = function()
                show_hidden_form = not show_hidden_form
                status_message = ""
            end,
            Row {
                width = "fill",
                height = "fill",
                align = "center",
                Text { text = "Otra red...", size = 13, color = "#f5f5f7ff" },
                Spacer { width = "fill" },
                Text { text = ">", size = 13, color = "#8e8e93ff" },
            },
        },
        Button {
            width = "fill",
            height = 42,
            padding = { top = 0, bottom = 0, left = 14, right = 14 },
            radius = 0,
            text_align = "left",
            color = "transparent",
            hover_color = "#ffffff10",
            onClick = function()
                os.execute("nm-connection-editor >/dev/null 2>&1 &")
            end,
            Row {
                width = "fill",
                height = "fill",
                align = "center",
                Text { text = "Ajustes avanzados (NetworkManager)...", size = 13, color = "#f5f5f7ff" },
                Spacer { width = "fill" },
                Text { text = ">", size = 13, color = "#8e8e93ff" },
            },
        },
    }))

    return blocks
end

return M