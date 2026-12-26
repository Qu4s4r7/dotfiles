-- ~/.config/revelation/widgets/tiles.lua
local Tiles = {}

local function font_meta()
    local colors = (config and config.colors) or {}
    local font_cfg = (config and config.font) or {}
    local sizes = font_cfg.pixelSize or {}
    return {
        text_color = colors.text or "#ffffff",
        accent = colors.accent or "#7fd4ec",
        family = font_cfg.family and font_cfg.family.main or nil,
        normal = sizes.normal or 13,
    }
end

local function label_text(value, size, color, bold)
    local m = font_meta()
    return Text {
        text = value,
        size = size or m.normal,
        font = m.family,
        color = color or m.text_color,
        bold = bold or false,
    }
end

function Tiles.pill(opts)
    opts = opts or {}
    local m = font_meta()
    local h = opts.height or 58

    return Button {
        width = opts.width or "fill",
        height = h,
        padding = 0,
        radius = h / 2,
        color = "transparent",
        hover_color = "#ffffff10",
        pressed_color = "#ffffff18",
        onClick = opts.on_click,

        Surface.glass {
            width = "fill",
            height = "fill",
            radius = h / 2,
            padding = 10,
            child = Row {
                width = "fill",
                height = "fill",
                align = "center",
                gap = 10,

                Rectangle {
                    width = 38,
                    height = 38,
                    radius = 19,
                    background = opts.badge_bg or "#2563eb",
                    padding = 0,
                    Row {
                        width = "fill",
                        height = "fill",
                        align = "center",
                        justify = "center",
                        Surface.svg(opts.icon, 18, opts.icon_fg or "#ffffff"),
                    },
                },

                Column {
                    height = "fill",
                    justify = "center",
                    gap = 1,
                    label_text(opts.title or "", 13, m.text_color, true),
                    (opts.subtitle and opts.subtitle ~= "")
                        and label_text(opts.subtitle, 11, "#e5e7ebcc", false)
                        or nil,
                },
            },
        },
    }
end

function Tiles.circle(opts)
    opts = opts or {}
    local m = font_meta()
    local size = opts.size or 64

    return Button {
        width = size,
        height = size,
        padding = 0,
        radius = size / 2,
        color = "transparent",
        hover_color = "#ffffff12",
        pressed_color = "#ffffff20",
        onClick = opts.on_click,

        Surface.glass {
            width = "fill",
            height = "fill",
            radius = size / 2,
            padding = 0,
            child = Row {
                width = "fill",
                height = "fill",
                align = "center",
                justify = "center",
                Surface.svg(
                    opts.icon,
                    opts.icon_size or 20,
                    opts.active and m.accent or m.text_color
                ),
            },
        },
    }
end

function Tiles.slider_card(opts)
    opts = opts or {}
    local m = font_meta()
    local pct = math.floor(math.max(0, math.min(100, tonumber(opts.value) or 0)) + 0.5)

    return Surface.glass {
        width = "fill",
        height = 74,
        radius = 22,
        padding = 12,
        child = Column {
            width = "fill",
            height = "fill",
            justify = "space-between",

            label_text(opts.label or "", 12, m.text_color, true),

            Row {
                width = "fill",
                align = "center",
                gap = 10,

                Surface.svg(opts.left_icon, 15, "#ffffffe6"),

                Slider {
                    id = opts.id,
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
                        if opts.on_change then
                            opts.on_change(rounded)
                        end
                    end,
                },

                Surface.svg(opts.right_icon, 17, "#ffffffe6"),
            },
        },
    }
end

return Tiles