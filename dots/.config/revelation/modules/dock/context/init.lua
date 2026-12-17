
local function normalize(value)
    if type(value) ~= "string" then
        return ""
    end

    return value:lower():gsub("[^%w]", "")
end

-- =========================================================
-- APLICACIONES
-- =========================================================

local function applicationAliases(app)
    local aliases = {}

    if app.id then
        local id = app.id:gsub("%.desktop$", "")

        aliases[#aliases + 1] = normalize(id)

        local lastPart = id:match("[^%.]+$")

        if lastPart then
            aliases[#aliases + 1] = normalize(lastPart)
        end
    end

    if app.name then
        aliases[#aliases + 1] = normalize(app.name)
    end

    return aliases
end

-- =========================================================
-- VENTANAS
-- =========================================================

local function matchesApplication(app, window)
    local windowClass = normalize(
        window.initialClass or window.class
    )

    if windowClass == "" then
        return false
    end

    for _, alias in ipairs(applicationAliases(app)) do
        if alias ~= "" then
            if windowClass == alias then
                return true
            end

            if #alias >= 4 and windowClass:sub(-#alias) == alias then
                return true
            end
        end
    end

    return false
end

local function getApplicationWindows(app)
    local result = {}

    for _, window in ipairs(Hyprland.windowList or {}) do
        local valid =
            window.mapped ~= false
            and window.hidden ~= true
            and type(window.address) == "string"
            and window.address:match("^0x[%da-fA-F]+$")

        if valid and matchesApplication(app, window) then
            table.insert(result, window)
        end
    end

    table.sort(result, function(a, b)
        local aHistory = tonumber(a.focusHistoryID) or math.huge
        local bHistory = tonumber(b.focusHistoryID) or math.huge

        return aHistory < bHistory
    end)

    return result
end

-- =========================================================
-- ENFOCAR VENTANA
-- =========================================================

local function focusApplicationWindow(window)
    if not window or type(window.address) ~= "string"
        or not window.address:match("^0x[%da-fA-F]+$") then
        return
    end

    local workspaceId = window.workspace
        and tonumber(window.workspace.id)

    if workspaceId then
        local ok, err = pcall(function()
            Hyprland.focusWorkspace(workspaceId)
        end)

        if not ok then
            print(
                "[rshell:dock] Error cambiando de workspace: "
                .. tostring(err)
            )
        end
    end

    local ok, result = pcall(function()
        return Hyprland.focusWindow(window.address)
    end)

    if not ok or result == false then
        print(
            "[rshell:dock] Error enfocando ventana: "
            .. tostring(result)
        )
    end
end

-- =========================================================
-- CERRAR VENTANAS
-- =========================================================

local function closeApplicationWindows(app)
    local windows = getApplicationWindows(app)

    for _, window in ipairs(windows) do
        os.execute(
            "hyprctl dispatch closewindow address:"
            .. window.address
            .. " >/dev/null 2>&1"
        )
    end

    print(
        "[rshell] Ventanas cerradas: "
        .. tostring(#windows)
        .. " (" .. (app.name or app.id) .. ")"
    )
end

-- =========================================================
-- FIJAR / QUITAR DEL DOCK
-- =========================================================

local function isApplicationPinned(app)
    local ok, result = pcall(function()
        return Applications.isPinned(app.id)
    end)

    if not ok then
        print(
            "[rshell:dock] Error consultando aplicación fijada: "
            .. tostring(result)
        )

        return false
    end

    return result == true
end

local function togglePinnedApplication(app)
    local pinned = isApplicationPinned(app)

    local ok, result = pcall(function()
        if pinned then
            return Applications.unpin(app.id)
        else
            return Applications.pin(app.id)
        end
    end)

    if not ok then
        print(
            "[rshell:dock] Error modificando aplicaciones fijadas: "
            .. tostring(result)
        )

        return
    end

    if result then
        print(
            pinned
                and "[rshell:dock] Aplicación quitada del dock: "
                    .. app.name
                or "[rshell:dock] Aplicación fijada al dock: "
                    .. app.name
        )
    end
end

-- =========================================================
-- ELEMENTOS DEL MENÚ
-- =========================================================

local function item(text, callback, command)
    return Button {
        text = text,
        text_align = "left",
        on_click = callback,
        command = command,

        width = 220,
        height = 32,
        radius = config.rounding.small,
        size = config.font.pixelSize.normal,

        color = "transparent",
        hover_color = config.colors.accent,
        pressed_color = config.colors.accent,
    }
end

-- =========================================================
-- BOTÓN DE VENTANA
-- =========================================================

local function windowItem(window, index)
    local title = window.title

    if type(title) ~= "string" or title == "" then
        title = window.initialTitle
    end

    if type(title) ~= "string" or title == "" then
        title = "Ventana " .. tostring(index)
    end

    local workspaceName = nil

    if window.workspace then
        workspaceName = window.workspace.name
            or window.workspace.id
    end

    local label = "  " .. title

    if workspaceName ~= nil then
        label = label .. "  ·  " .. tostring(workspaceName)
    end

    return item(label, function()
        focusApplicationWindow(window)
    end)
end

-- =========================================================
-- MÓDULO
-- =========================================================

return {
    name = "dock-context",

    window = {
        popup = true,
        layer = "overlay",
        anchor = "bottom-left",
        attach = "button",

        offset = {
            x = 0,
            y = 6,
        },

        close_on_select = true,
        keyboard = true,
    },

    render = function()
        local appId = Input.get("dock-context-app")
        local app = nil

        if appId and appId ~= "" then
            local ok, result = pcall(function()
                return Applications.get(appId)
            end)

            if ok then
                app = result
            end
        end

        if not app then
            return Column {}
        end

        local windows = getApplicationWindows(app)
        local windowCount = #windows
        local pinned = isApplicationPinned(app)

        local elements = {
            Text {
                text = app.name or "Aplicación",
                size = config.font.pixelSize.normal,
                bold = true,
                color = config.colors.text,
            },
        }

        -- =================================================
        -- VENTANAS ABIERTAS
        -- =================================================

        if windowCount > 0 then
            table.insert(elements, Rectangle {
                width = "fill",
                height = 1,
                color = "#ffffff22",
                margin = config.menu.padding,
            })

            table.insert(elements, Text {
                text = "VENTANAS ABIERTAS",
                size = config.font.pixelSize.small,
                bold = true,
                color = config.colors.text,
            })

            for index, window in ipairs(windows) do
                table.insert(
                    elements,
                    windowItem(window, index)
                )
            end
        end

        -- =================================================
        -- ACCIONES
        -- =================================================

        table.insert(elements, Rectangle {
            width = "fill",
            height = 1,
            color = "#ffffff22",
            margin = config.menu.padding,
        })

        table.insert(
            elements,
            item("Abrir nueva ventana", nil, app.exec)
        )

        table.insert(
            elements,
            item(
                pinned and "Quitar del dock" or "Fijar al dock",
                function()
                    togglePinnedApplication(app)
                end
            )
        )

        if windowCount > 0 then
            table.insert(
                elements,
                item("Cerrar todas las ventanas", function()
                    closeApplicationWindows(app)
                end)
            )
        end

        return Column {
            padding = config.menu.padding,
            radius = config.rounding.small,
            background = config.colors.backgroundMenu,

            table.unpack(elements),
        }
    end,
}
