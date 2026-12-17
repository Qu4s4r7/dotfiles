-- modules/bar/controlCenter/init.lua

local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local ICON_DIR = "assets/icons/"
local PANEL_W = 320

local state = {
    focus_on = false,
    recording = true,
    media_playing = false,
    media_title = "I Did",
    media_artist = "G Herbo - Lil Herb:...",
}

local function icon_path(name)
    if not name or name == "" then
        return nil
    end
    if name:find("^/") or name:find("%.svg$") then
        return name
    end
    return ICON_DIR .. name .. ".svg"
end

local function svg_icon(name, size, color)
    local path = icon_path(name)
    if not path then
        return nil
    end
    return Svg {
        path = path,
        width = size or 16,
        height = size or 16,
        color = color or colors.text or "#ffffff",
    }
end

local function text(value, size, color, bold)
    return Text {
        text = value,
        size = size or font_sizes.normal or 13,
        font = font_family,
        color = color or colors.text or "#ffffff",
        bold = bold or false,
    }
end

local function glass_surface(width, height, radius, padding, ...)
    return Rectangle {
        width = width,
        height = height,
        radius = radius or 20,
        background = colors.backgroundMenu or "#ffffff1c",
        border_width = menu_cfg.borderWidth or menu_cfg.border_width or dock.borderWidth or dock.border_width or 1,
        border_color = menu_cfg.borderColor or menu_cfg.border_color or dock.borderColor or dock.border_color or "#ffffff26",
        border_center_color = menu_cfg.borderCenterColor or menu_cfg.border_center_color or dock.borderCenterColor or dock.border_center_color or colors.outline or "#ffffff66",
        padding = padding or 12,
        ...
    }
end

-- Tile pill con badge circular a la izquierda (Wi-Fi, Bluetooth, AirDrop/QuickShare)
local function pill_tile(icon_name, title, subtitle, width, height, badge_bg, icon_fg, on_click)
    return Button {
        width = width,
        height = height,
        padding = 0,
        radius = height / 2,
        color = "transparent",
        hover_color = "#ffffff10",
        pressed_color = "#ffffff18",
        onClick = on_click,

        glass_surface("fill", "fill", height / 2, 10,
            Row {
                width = "fill",
                height = "fill",
                align = "center",
                gap = 10,

                Rectangle {
                    width = 38,
                    height = 38,
                    radius = 19,
                    background = badge_bg or "#2563eb",
                    padding = 0,
                    Row {
                        width = "fill",
                        height = "fill",
                        align = "center",
                        justify = "center",
                        svg_icon(icon_name, 18, icon_fg or "#ffffff"),
                    },
                },

                Column {
                    height = "fill",
                    justify = "center",
                    gap = 1,
                    text(title, 13, colors.text or "#ffffff", true),
                    subtitle ~= "" and text(subtitle, 11, "#e5e7ebcc", false) or nil,
                },
            }
        ),
    }
end

-- Tile circular solo icono (Appearance, Window/Grid, Clipboard/Dock, etc.)
local function circle_tile(icon_name, size, icon_sz, active, on_click)
    local accent = colors.accent or "#7fd4ec"
    return Button {
        width = size,
        height = size,
        padding = 0,
        radius = size / 2,
        color = "transparent",
        hover_color = "#ffffff12",
        pressed_color = "#ffffff20",
        onClick = on_click,

        glass_surface("fill", "fill", size / 2, 0,
            Row {
                width = "fill",
                height = "fill",
                align = "center",
                justify = "center",
                svg_icon(icon_name, icon_sz or 20, active and accent or (colors.text or "#ffffff")),
            }
        ),
    }
end

local function media_icon_btn(icon_name, size, on_click)
    return Button {
        width = 30,
        height = 28,
        padding = 4,
        radius = 8,
        color = "transparent",
        hover_color = "#ffffff18",
        pressed_color = "#ffffff26",
        onClick = on_click,
        svg_icon(icon_name, size or 16, "#ffffffd8"),
    }
end

local function slider_card(slider_id, label, left_icon, right_icon, value, on_change)
    local pct = math.floor(math.max(0, math.min(100, tonumber(value) or 0)) + 0.5)

    return glass_surface("fill", 74, 22, 12,
        Column {
            width = "fill",
            height = "fill",
            justify = "space-between",

            text(label, 12, colors.text or "#ffffff", true),

            Row {
                width = "fill",
                align = "center",
                gap = 10,

                svg_icon(left_icon, 15, "#ffffffe6"),

                Slider {
                    id = slider_id,
                    value = pct,
                    min = 0,
                    max = 100,
                    step = 1,
                    width = "fill",
                    height = 20,
                    track_height = 4,
                    thumb_radius = 6.5,
                    track_color = "#ffffff45",
                    active_color = "#ffffff",
                    thumb_color = "#ffffff",
                    onChange = function(val)
                        local rounded = math.floor((tonumber(val) or pct) + 0.5)
                        rounded = math.max(0, math.min(100, rounded))
                        if on_change then
                            on_change(rounded)
                        end
                    end,
                },

                svg_icon(right_icon, 17, "#ffffffe6"),
            },
        }
    )
end

local function current_brightness()
    if Brightness then
        local val = Brightness.percentage or Brightness.value
        if val ~= nil then
            return tonumber(val) or 0
        end
    end
    return 55
end

local function current_volume()
    if Volume then
        local val = Volume.percentage or Volume.volume
        if val ~= nil then
            return tonumber(val) or 0
        end
    end
    return 42
end

local function set_brightness(val)
    if Brightness and Brightness.set then
        Brightness.set(val)
    else
        os.execute("brightnessctl set " .. val .. "% >/dev/null 2>&1 &")
    end
end

local function set_volume(val)
    if Volume and Volume.set then
        Volume.set(val)
    else
        os.execute("wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. (val / 100) .. " >/dev/null 2>&1 &")
    end
end

local function wifi_status()
    if Network then
        local enabled = Network.wifiEnabled == true
        local name = (Network.networkName and Network.networkName ~= "") and Network.networkName or "On"
        return enabled, enabled and name or "Off"
    end
    return true, "bbsn-5G"
end

local function bt_status()
    if Bluetooth then
        local powered = Bluetooth.powered == true
        return powered, powered and "On" or "Off"
    end
    return true, "On"
end

return {
    name = "control-center",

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
            right = 0,
        },

        close_on_select = false,
        keyboard = true,
    },

    render = function()
        local col_w = (PANEL_W - 10) / 2
        local circ_sz = 64
        local circ_gap = (col_w - (circ_sz * 2))

        local wifi_on, wifi_sub = wifi_status()
        local bt_on, bt_sub = bt_status()
        local brightness_val = current_brightness()
        local volume_val = current_volume()
        local vol_icon = (Volume and Volume.muted) and "volume-mute-symbolic" or "volume-symbolic"

        return Column {
            width = PANEL_W,
            padding = 0,
            gap = 10,
            radius = rounding.large or 26,
            background = "transparent",

            -- BLOQUE SUPERIOR: Izquierda (Wi-Fi, Bluetooth, Share) | Derecha (Media card + 2 círculos)
            Row {
                width = "fill",
                gap = 10,

                -- Columna izquierda (3 pills)
                Column {
                    width = col_w,
                    gap = 10,

                    pill_tile(
                        "wifi-symbolic",
                        "Wi-Fi",
                        wifi_sub,
                        "fill",
                        58,
                        wifi_on and "#2563eb" or "#ffffff24",
                        "#ffffff",
                        function()
                            Menu.toggle("networkMenu")
                        end
                    ),

                    pill_tile(
                        "bluetooth-symbolic",
                        "Bluetooth",
                        bt_sub,
                        "fill",
                        58,
                        bt_on and "#2563eb" or "#ffffff24",
                        "#ffffff",
                        function()
                            if Bluetooth and Bluetooth.toggle then
                                Bluetooth.toggle()
                            else
                                os.execute("bluetoothctl power toggle >/dev/null 2>&1 &")
                            end
                        end
                    ),

                    pill_tile(
                        "share-symbolic",
                        "Quick Share",
                        "Contacts Only",
                        "fill",
                        66,
                        "#2563eb",
                        "#ffffff",
                        function()
                            os.execute("foot --app-id=foot-float >/dev/null 2>&1 &")
                        end
                    ),
                },

                -- Columna derecha (Tarjeta multimedia + 2 botones circulares)
                Column {
                    width = col_w,
                    gap = 10,

                    glass_surface("fill", 126, 22, 12,
                        Column {
                            width = "fill",
                            height = "fill",
                            justify = "space-between",

                            Row {
                                width = "fill",
                                align = "center",
                                gap = 10,

                                Rectangle {
                                    width = 40,
                                    height = 40,
                                    radius = 10,
                                    background = "#ffffff22",
                                    padding = 0,
                                    Row {
                                        width = "fill",
                                        height = "fill",
                                        align = "center",
                                        justify = "center",
                                        svg_icon("music-symbolic", 20, "#ffffff"),
                                    },
                                },

                                Column {
                                    gap = 2,
                                    text(state.media_title, 13, colors.text or "#ffffff", true),
                                    text(state.media_artist, 11, "#e5e7ebbb", false),
                                },
                            },

                            Row {
                                width = "fill",
                                justify = "center",
                                align = "center",
                                gap = 18,

                                media_icon_btn("prev-symbolic", 16, function()
                                    os.execute("playerctl previous >/dev/null 2>&1 &")
                                end),

                                media_icon_btn(state.media_playing and "pause-symbolic" or "play-symbolic", 18, function()
                                    state.media_playing = not state.media_playing
                                    os.execute("playerctl play-pause >/dev/null 2>&1 &")
                                end),

                                media_icon_btn("next-symbolic", 16, function()
                                    os.execute("playerctl next >/dev/null 2>&1 &")
                                end),
                            },
                        }
                    ),

                    Row {
                        width = "fill",
                        gap = circ_gap,

                        circle_tile("monitor-symbolic", circ_sz, 20, false, function()
                            os.execute("foot --app-id=foot-btop btop >/dev/null 2>&1 &")
                        end),

                        circle_tile("clipboard-symbolic", circ_sz, 20, false, function()
                            os.execute("foot --app-id=foot-clip sh -c 'cliphist list | fzf --no-sort | cliphist decode | wl-copy' >/dev/null 2>&1 &")
                        end),
                    },
                },
            },

            -- SLIDER DISPLAY
            slider_card(
                "display-slider",
                "Display",
                "brightness-symbolic",
                "monitor-symbolic",
                brightness_val,
                function(val)
                    set_brightness(val)
                end
            ),

            -- SLIDER SOUND
            slider_card(
                "sound-slider",
                "Sound",
                vol_icon,
                "settings-symbolic",
                volume_val,
                function(val)
                    set_volume(val)
                end
            ),
        }
    end,
}