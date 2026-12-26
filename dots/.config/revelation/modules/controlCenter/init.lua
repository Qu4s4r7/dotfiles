-- modules/bar/controlCenter/init.lua
local colors = config.colors or {}
local rounding = config.rounding or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local PANEL_W = 320

local state = {
    focus_on = false,
    recording = true,
    media_playing = false,
    media_title = "I Did",
    media_artist = "G Herbo - Lil Herb:...",
}

local function text(value, size, color, bold)
    return Text {
        text = value,
        size = size or font_sizes.normal or 13,
        font = font_family,
        color = color or colors.text or "#ffffff",
        bold = bold or false,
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
        Surface.svg(icon_name, size or 16, "#ffffffd8"),
    }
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
        offset = { x = 0, y = 8 },
        margin = { top = 0, right = 0 },
        close_on_select = false,
        keyboard = true,
    },

    render = function()
        local col_w = (PANEL_W - 10) / 2
        local circ_sz = 64
        local circ_gap = col_w - (circ_sz * 2)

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

            Row {
                width = "fill",
                gap = 10,

                Column {
                    width = col_w,
                    gap = 10,

                    Tiles.pill {
                        icon = "wifi-symbolic",
                        title = "Wi-Fi",
                        subtitle = wifi_sub,
                        height = 58,
                        badge_bg = wifi_on and "#2563eb" or "#ffffff24",
                        on_click = function() Menu.toggle("networkMenu") end,
                    },

                    Tiles.pill {
                        icon = "bluetooth-symbolic",
                        title = "Bluetooth",
                        subtitle = bt_sub,
                        height = 58,
                        badge_bg = bt_on and "#2563eb" or "#ffffff24",
                        on_click = function()
                            if Bluetooth and Bluetooth.toggle then
                                Bluetooth.toggle()
                            else
                                os.execute("bluetoothctl power toggle >/dev/null 2>&1 &")
                            end
                        end,
                    },

                    Tiles.pill {
                        icon = "share-symbolic",
                        title = "Quick Share",
                        subtitle = "Contacts Only",
                        height = 66,
                        badge_bg = "#2563eb",
                        on_click = function()
                            os.execute("foot --app-id=foot-float >/dev/null 2>&1 &")
                        end,
                    },
                },

                Column {
                    width = col_w,
                    gap = 10,

                    Surface.glass {
                        width = "fill",
                        height = 126,
                        radius = 22,
                        padding = 12,
                        child = Column {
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
                                        Surface.svg("music-symbolic", 20, "#ffffff"),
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
                        },
                    },

                    Row {
                        width = "fill",
                        gap = circ_gap,

                        Tiles.circle {
                            icon = "monitor-symbolic",
                            size = circ_sz,
                            icon_size = 20,
                            on_click = function()
                                os.execute("foot --app-id=foot-btop btop >/dev/null 2>&1 &")
                            end,
                        },

                        Tiles.circle {
                            icon = "clipboard-symbolic",
                            size = circ_sz,
                            icon_size = 20,
                            on_click = function()
                                os.execute("foot --app-id=foot-clip sh -c 'cliphist list | fzf --no-sort | cliphist decode | wl-copy' >/dev/null 2>&1 &")
                            end,
                        },
                    },
                },
            },

            Tiles.slider_card {
                id = "display-slider",
                label = "Display",
                left_icon = "brightness-symbolic",
                right_icon = "monitor-symbolic",
                value = brightness_val,
                on_change = set_brightness,
            },

            Tiles.slider_card {
                id = "sound-slider",
                label = "Sound",
                left_icon = vol_icon,
                right_icon = "settings-symbolic",
                value = volume_val,
                on_change = set_volume,
            },
        }
    end,
}