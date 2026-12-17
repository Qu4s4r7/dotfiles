
return function()
    -- No mostrar porcentajes si no existe una batería.
    if not Battery.available then
        return Text {
            text = "—",
            font = "Inter",
            size = 13,
            color = config.colors.text,
            align = "center",
        }
    end

    -- Tamaños de la batería.
    local BODY_WIDTH = { [true] = 40, [false] = 24 }

    -- Porcentaje entre 0 y 100.
    local percentage = math.max(
        0,
        math.min(100, Battery.percentage)
    )

    -- Estado de carga.
    local isCharging = Battery.isCharging
    local isLow = percentage <= Battery.low

    -- Color de la batería.
    local fillColor = isLow
        and "#ff453a"
        or config.colors.accent

    -- Texto del porcentaje.
    local percentageText = string.format(
        "%.0f%%",
        percentage
    )

    -- Indicador de carga.
    local statusIcon = isCharging and "⚡" or ""

    return Row {
        height = "100%",
        width = "auto",
        gap = 1,
        align = "center",
        justify = "center",

        -- Indicador visual de batería.
        Rectangle {
            width = BODY_WIDTH[isCharging],
            height = 14,
            radius = config.rounding.unsharpen,
            background = "#454545",
            clip = true,

            -- Relleno proporcional al porcentaje.
            Rectangle {
                width = string.format("%.2f%%", percentage),
                height = "100%",
                background = fillColor,
                align = "start",
                justify = "start",
            },
            
        },
        Rectangle {
            width = 2,
            height = 8,
            background = "#454545",
        },

    }
end
