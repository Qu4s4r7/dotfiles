local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local ICON_DIR = "assets/icons/"
local MENU_W = 300
local ROW_W = MENU_W - 16

local selected_address = nil
local show_available_devices = true
local status_message = ""
local did_initial_refresh = false

local function device_icon(dev, is_active)
    if dev.icon and dev.icon ~= "" then
        if dev.icon:find("^/") or dev.icon:find("%.svg$") then
            return dev.icon
        end
    end

    if is_active then
        return ICON_DIR .. "bluetooth-active-symbolic.svg"
    end

    return ICON_DIR .. "bluetooth-symbolic.svg"
end

local function refresh_bt_state()
    pcall(function()
        if Bluetooth.refresh then
            Bluetooth.refresh()
        end
        if Bluetooth.update then
            Bluetooth.update()
        end
    end)
end

local function connect_to_device(dev)
    if not dev or not dev.address or dev.address == "" then
        return
    end

    status_message = "Conectando..."
    local ok, err = pcall(function()
        Bluetooth.connect(dev.address)
    end)

    if not ok then
        status_message = tostring(err or "Error al conectar")
        return
    end

    selected_address = nil
    refresh_bt_state()
end

local function disconnect_device(dev)
    status_message = "Desconectando..."
    local ok, err = pcall(function()
        Bluetooth.disconnect(dev and dev.address or nil)
    end)

    if not ok then
        status_message = tostring(err or "Error al desconectar")
        return
    end

    refresh_bt_state()
end

local function forget_device(dev)
    if not dev or not dev.address or dev.address == "" then
        return
    end

    status_message = ""
    local ok, err = pcall(function()
        Bluetooth.forget(dev.address)
    end)

    if not ok then
        status_message = tostring(err or "Error al olvidar dispositivo")
        return
    end

    if selected_address == dev.address then
        selected_address = nil
    end

    refresh_bt_state()
end

local function device_row(dev, is_connected)
    local label = (dev.name and dev.name ~= "") and dev.name or dev.address
    local is_expanded = (not is_connected) and (selected_address == dev.address)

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
            if is_connected then
                disconnect_device(dev)
                return
            end

            if selected_address == dev.address then
                selected_address = nil
            else
                selected_address = dev.address
            end
        end,

        Row {
            width = "fill",
            height = "fill",
            align = "center",
            gap = 10,

            Svg {
                path = device_icon(dev, is_connected or dev.paired),
                width = 18,
                height = 18,
                color = (is_connected or dev.paired)
                    and (colors.accent or "#2b82f6")
                    or (colors.text or "#ffffff"),
            },

            Text {
                text = label,
                size = font_sizes.normal or 14,
                font = font_family,
                color = colors.text or "#ffffff",
            },

            Spacer {
                width = "fill",
            },

            Text {
                text = is_connected and "Conectado" or (dev.paired and "Vinculado" or ""),
                size = font_sizes.small or 11,
                font = font_family,
                color = is_connected and (colors.accent or "#2b82f6") or "#8e8e93",
            },
        },
    }

    if not is_expanded then
        return row_btn
    end

    local actions = {
        Button {
            text = dev.paired and "Conectar" or "Vincular",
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
                connect_to_device(dev)
            end,
        },
    }

    if dev.paired then
        table.insert(actions, Button {
            text = "Olvidar",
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
                forget_device(dev)
            end,
        })
    end

    table.insert(actions, Button {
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
            selected_address = nil
            status_message = ""
        end,
    })

    return Column {
        width = ROW_W,
        height = "auto",
        padding = 6,
        radius = rounding.small or 8,
        background = colors.background or "#222225",
        gap = 6,
        row_btn,
        Row {
            width = "fill",
            gap = 6,
            table.unpack(actions),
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
    name = "bluetoothMenu",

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
            if selected_address then
                selected_address = nil
                status_message = ""
            end
        end
    end,

    render = function()
        local state = Bluetooth
        local bt_on = state.powered == true

        if not did_initial_refresh then
            did_initial_refresh = true
            refresh_bt_state()
            bt_on = state.powered == true
        end

        local connected_dev = state.connectedDevice
        local paired_list = state.pairedDevices or {}
        local available_list = state.availableDevices or {}
        local backend_error = state.lastError or ""
        local is_busy = state.busy == true

        if not is_busy and (status_message == "Conectando..." or status_message == "Desconectando...") then
            status_message = ""
        end

        local body_children = {}

        -- Dispositivo conectado / vinculados
        table.insert(body_children, section_label("Dispositivos vinculados"))

        local has_paired_or_connected = false

        if bt_on and connected_dev then
            table.insert(body_children, device_row(connected_dev, true))
            has_paired_or_connected = true
        end

        if bt_on then
            for _, dev in ipairs(paired_list) do
                local is_same_connected = connected_dev and connected_dev.address == dev.address
                if not is_same_connected then
                    table.insert(body_children, device_row(dev, dev.connected == true))
                    has_paired_or_connected = true
                end
            end
        end

        if not has_paired_or_connected then
            table.insert(body_children, Text {
                text = bt_on and "Sin dispositivos vinculados" or "Bluetooth desactivado",
                width = "fill",
                size = font_sizes.small or 12,
                font = font_family,
                color = "#8e8e93",
            })
        end

        table.insert(body_children, divider())

        -- Dispositivos disponibles
        table.insert(body_children, Button {
            width = ROW_W,
            height = 28,
            padding = 4,
            radius = rounding.small or 6,
            color = "transparent",
            hover_color = "#ffffff10",
            pressed_color = "#ffffff18",
            onClick = function()
                show_available_devices = not show_available_devices
            end,

            Row {
                width = "fill",
                height = "fill",
                align = "center",

                Text {
                    text = "Dispositivos disponibles",
                    size = font_sizes.small or 12,
                    font = font_family,
                    color = "#8e8e93",
                },

                Spacer {
                    width = "fill",
                },

                Svg {
                    path = show_available_devices
                        and (ICON_DIR .. "chevron-down-symbolic.svg")
                        or (ICON_DIR .. "chevron-up-symbolic.svg"),
                    width = 14,
                    height = 14,
                    color = "#8e8e93",
                },
            },
        })

        if bt_on and show_available_devices then
            local count = 0
            for _, dev in ipairs(available_list) do
                if not dev.paired and not dev.connected then
                    table.insert(body_children, device_row(dev, false))
                    count = count + 1
                end
            end

            if count == 0 then
                table.insert(body_children, Text {
                    text = state.scanning and "Buscando dispositivos..." or "No hay dispositivos disponibles",
                    width = "fill",
                    size = font_sizes.small or 12,
                    font = font_family,
                    color = "#8e8e93",
                })
            end
        end

        local msg_to_show = backend_error ~= "" and backend_error or status_message
        if msg_to_show ~= "" then
            table.insert(body_children, Text {
                text = msg_to_show,
                width = "fill",
                size = font_sizes.small or 12,
                font = font_family,
                color = backend_error ~= "" and "#f38ba8" or "#a1a1aa",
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

            -- Header: Bluetooth + Switch
            Row {
                width = ROW_W,
                height = 30,
                padding = 4,
                align = "center",

                Text {
                    text = "Bluetooth",
                    size = font_sizes.normal or 15,
                    font = font_family,
                    color = colors.text or "#ffffff",
                },

                Spacer {
                    width = "fill",
                },

                Switch {
                    id = "bluetooth-switch",
                    value = bt_on,
                    width = 42,
                    height = 22,
                    thumb_padding = 2,
                    active_color = colors.accent or "#2b82f6",
                    inactive_color = "#ffffff2e",
                    thumb_color = "#ffffff",
                    onChange = function(checked)
                        pcall(function()
                            Bluetooth.enable(checked)
                        end)
                        refresh_bt_state()
                    end,
                },
            },

            ScrollView {
                id = "bluetooth-list-scroll",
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

            footer_action("Buscar dispositivos", function()
                status_message = ""
                pcall(function()
                    if Bluetooth.scan then
                        Bluetooth.scan()
                    end
                end)
                refresh_bt_state()
            end),

            footer_action("Ajustes de Bluetooth...", function()
                os.execute("blueman-manager >/dev/null 2>&1 &")
            end),
        }
    end,
}