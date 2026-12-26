-- modules/lock/init.lua
local PASSWORD_FIELD_ID = "lock_password"
local BatteryWidget = require("modules.bar.battery")

local colors = config.colors or {}
local dt_cfg = config.datetime or {}
local font_size = (config.font and config.font.pixelSize) or {}

local ACCENT = colors.accent or "#007AFE"
local TEXT_COLOR = colors.colText or colors.text or "#ffffff"

local show_help_message = false

local function read_and_clear_password()
    if Input and Input.has and not Input.has(PASSWORD_FIELD_ID) then
        return false
    end

    Lock.submit(PASSWORD_FIELD_ID, "unlock")
    if Input and Input.clear then
        Input.clear(PASSWORD_FIELD_ID)
    end
    show_help_message = false
    return true
end

local function format_date_label()
    if Time and Time.date and Time.date ~= "" then
        return Time.date
    end
    return os.date(dt_cfg.dateFormat or "%a %d %b")
end

local function format_clock_label()
    local raw = nil
    if Time and Time.time and Time.time ~= "" then
        raw = Time.time
    else
        raw = os.date(dt_cfg.format or "%I:%M")
    end

    if type(raw) == "string" then
        raw = raw:gsub("%s*[APap][Mm]%s*$", "")
        raw = raw:match("^%s*(.-)%s*$") or raw
    end
    return raw
end

local function capitalize_first(str)
    if type(str) ~= "string" or str == "" then
        return ""
    end
    return str:sub(1, 1):upper() .. str:sub(2)
end

local function resolve_user_name()
    local user = os.getenv("USER") or os.getenv("LOGNAME") or "user"
    return capitalize_first(user)
end

local function render_lock_content(_output)
    local snap = (Lock and Lock.snapshot and Lock.snapshot()) or Lock or {}
    local verifying = snap.verifying == true
    local failed = snap.failed == true
    local error_msg = snap.error or ""
    local attempts = snap.attempts or 0

    local status_text = "Touch ID or Enter Password"
    local status_color = "#ffffffb3"

    if verifying then
        status_text = "Verificando con PAM..."
        status_color = ACCENT
    elseif failed and error_msg ~= "" then
        local suffix = attempts > 1 and (" (" .. tostring(attempts) .. ")") or ""
        status_text = "Contraseña incorrecta" .. suffix
        status_color = "#FF7B72"
    elseif show_help_message then
        status_text = "Escribe tu clave y presiona Enter"
        status_color = "#FFD166"
    end

    local pill_radius = (config.rounding and config.rounding.full) or 9999

    return Container {
        kind = "stack",
        width = "fill",
        height = "fill",
        clip = true,
        children = {
            -- Fondo a pantalla completa
            Image {
                path = config.background.wallpaper,
                width = "fill",
                height = "fill",
                fit = "cover",
            },

            -- Oscurecimiento / contraste sobre el wallpaper
            Container {
                kind = "stack",
                width = "fill",
                height = "fill",
                background = "#00000034",
            },

            Row {
                width = "fill",
                height = config.bar.height,
                align = "center",
                justify = "end",
                gap = config.bar.gap,
                padding = {
                    right = config.bar.padding,
                },
                BatteryWidget(),
                BarButton.icon {
                    icon = "hibernate-symbolic",
                    menu = "toolMenu",
                },
                BarButton.icon {
                    icon = "sleep-symbolic",
                    menu = "toolMenu",
                },
                BarButton.icon {
                    icon = "restart-symbolic",
                    menu = "toolMenu",
                },
                BarButton.icon {
                    icon = "power-symbolic",
                    menu = "toolMenu",
                },
            },
            Column {
                width = "fill",
                height = "fill",
                align = "center",
                justify = "space-between",
                Column {
                    width = "fill",
                    align = "center",
                    padding = {
                        top = 80,
                    },
                    Text {
                        text = format_date_label(),
                        size = 30,
                        font = config.font.family.numbers,
                        color = "#ffffff9b",
                        bold = true,
                    },
                    Text {
                        text = format_clock_label(),
                        size = 140,
                        font = config.font.family.numbers,
                        color = "#ffffffb8",
                        bold = true,
                    },
                },
                Column {
                    width = "fill",
                    align = "center",
                    padding = {
                        bottom = 60,
                    },
                    gap = 10,
                    Rectangle {
                        width = 60,
                        height = 60,
                        color = "#7f7f7f",
                        radius = config.rounding.full,
                        clip = true,
                        Svg {
                            path = "~/.config/revelation/assets/icons/user-default.svg",
                            width = "fill",
                            height = "fill",
                        },
                    },
                    Text {
                        text = resolve_user_name(),
                        size = config.font.pixelSize.normal,
                        font = config.font.family.numbers,
                        color = config.colors.colText,
                        bold = true,
                    },
                    TextField {
                        id = PASSWORD_FIELD_ID,
                        placeholder = status_text,
                        password = true,
                        width = 200,
                        height = 30,
                        size = font_size.normal or 14,
                        padding = 14,
                        radius = pill_radius,
                        background = "transparent",
                        border_color = ACCENT,
                        text_color = TEXT_COLOR,
                        placeholder_color = status_color,
                        cursor_color = TEXT_COLOR,
                    },
                },
            },
        },
    }
end

return {
    name = "lock",
    window = {
        kind = "lock",
        layer = "overlay",
        anchor = "all",
        width = 0,
        height = 0,
        exclusive = true,
        interactive = true,
        live = true,
        open = false,
    },
    render = render_lock_content,
    on_key = function(key)
        if key == "Return" or key == "KP_Enter" then
            read_and_clear_password()
            return true
        end
        if key == "Escape" then
            show_help_message = false
            if Input and Input.clear then
                Input.clear(PASSWORD_FIELD_ID)
            end
            return true
        end
        return false
    end,
}