local dock = config.dock
local colors = config.colors or {}
local rounding = config.rounding or {}
local appearance = config.appearance or {}

local HOME = os.getenv("HOME") or ""
local XDG_CONFIG_HOME = os.getenv("XDG_CONFIG_HOME")
local CONFIG_DIR = (XDG_CONFIG_HOME and XDG_CONFIG_HOME ~= "")
    and (XDG_CONFIG_HOME .. "/revelation")
    or (HOME .. "/.config/revelation")
local THEME_PATH = CONFIG_DIR .. "/config.json"

local TRASH_PATH = HOME .. "/.local/share/Trash/files"
local ICON_THEME = type(appearance.icons) == "string" and appearance.icons ~= ""
    and appearance.icons
    or "Revelation"
local FALLBACK_ICONS_PATH = HOME .. "/.local/share/icons/Revelation/places"

local function fileExists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

local function resolvePlaceIcon(filename)
    local candidates = {
        HOME .. "/.local/share/icons/" .. ICON_THEME .. "/places/" .. filename,
        HOME .. "/.icons/" .. ICON_THEME .. "/places/" .. filename,
        FALLBACK_ICONS_PATH .. "/" .. filename,
    }

    for _, candidate in ipairs(candidates) do
        if fileExists(candidate) then
            return candidate
        end
    end

    return candidates[1]
end

local function resolveDockPadding()
    local p = dock.padding
    if type(p) == "table" then
        return {
            top = tonumber(p.top) or 0,
            bottom = tonumber(p.bottom) or 0,
            left = tonumber(p.left) or 0,
            right = tonumber(p.right) or 0,
        }
    end
    local n = tonumber(p) or 0
    return { top = n, bottom = n, left = n, right = n }
end

-- =========================================================
-- DIMENSIONES
-- =========================================================

local BASE_HEIGHT = tonumber(dock.height) or 60
local DOCK_MARGIN = tonumber(dock.margin) or 0
local DOCK_PADDING = resolveDockPadding()
local DOCK_GAP = tonumber(dock.gap) or 0
local SLOT_SIZE = math.max(24, BASE_HEIGHT - DOCK_PADDING.top - DOCK_PADDING.bottom)
local TOOLTIP_SPACE = 44
local DOT_SIZE = 5
local ICON_SIZE = math.floor(SLOT_SIZE * 0.78)

-- =========================================================
-- APLICACIONES
-- =========================================================

local applications = {}
local installedApplications = Applications.list() or {}
local pinnedById = {}

-- Normaliza identificadores para comparar clases de ventanas.
local function normalize(value)
    if type(value) ~= "string" then
        return ""
    end

    return value:lower():gsub("[^%w]", "")
end

-- Obtiene identificadores posibles de una aplicación.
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

-- Comprueba si una ventana pertenece a una aplicación.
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

-- Resuelve el icono de una aplicación.
local function loadApplicationIcon(app)
    if not app.iconPath then
        local ok, path = pcall(function()
            return Applications.icon(app.id)
        end)

        if ok then
            app.iconPath = path
        end
    end
end

-- Limpia placeholders típicos de un campo Exec de archivos .desktop (%u, %U, %f, %F, etc.).
local function cleanDesktopExec(exec)
    if type(exec) ~= "string" then
        return nil
    end

    local cleaned = exec:gsub("%%[fFuUdDnNickvm]", ""):gsub("%s+$", "")
    if cleaned == "" then
        return nil
    end

    return cleaned
end

-- Detecta si una aplicación fijada corresponde al finder / gestor de archivos principal.
local function isFinderApp(app)
    if not app then
        return false
    end

    local id = normalize(app.id or "")
    local name = normalize(app.name or "")

    return id:find("finder", 1, true) ~= nil
        or id:find("dolphin", 1, true) ~= nil
        or name == "finder"
end

-- Carga aplicaciones fijadas.
for _, id in ipairs(dock.pinnedApps or {}) do
    if type(id) == "string" then
        local app = Applications.get(id)

        if app then
            loadApplicationIcon(app)

            table.insert(applications, app)
            pinnedById[app.id] = app

            local found = false

            for _, installed in ipairs(installedApplications) do
                if installed.id == app.id then
                    found = true
                    break
                end
            end

            if not found then
                table.insert(installedApplications, app)
            end
        else
            print("[revelation] Aplicación fijada no encontrada: " .. id)
        end
    end
end

-- =========================================================
-- REORDENAMIENTO POR ARRASTRE
-- =========================================================

local function persistPinnedOrder(ids)
    local f = io.open(THEME_PATH, "r")
    if not f then
        return
    end
    local raw = f:read("*a")
    f:close()
    if not raw or raw == "" then
        return
    end

    local encoded = {}
    for _, id in ipairs(ids) do
        local escaped = tostring(id):gsub("\\", "\\\\"):gsub('"', '\\"')
        table.insert(encoded, '"' .. escaped .. '"')
    end
    local arrayStr = "[" .. table.concat(encoded, ", ") .. "]"

    local updated, count
    if raw:match('"pinnedApps"%s*:%s*%[.-%]') then
        updated, count = raw:gsub('("pinnedApps"%s*:%s*)%[.-%]', "%1" .. arrayStr, 1)
    elseif raw:match('"dock"%s*:%s*{') then
        updated, count = raw:gsub(
            '("dock"%s*:%s*{)',
            '%1\n    "pinnedApps": ' .. arrayStr .. ",",
            1
        )
    end

    if count and count > 0 and updated then
        local out = io.open(THEME_PATH, "w")
        if out then
            out:write(updated)
            out:close()
        end
    end
end

Dock = Dock or {}

function Dock.reorder(fromIdx, toIdx)
    fromIdx = tonumber(fromIdx)
    toIdx = tonumber(toIdx)

    if not fromIdx or not toIdx or fromIdx == toIdx then
        return false
    end

    if fromIdx < 1 or fromIdx > #applications or toIdx < 1 or toIdx > (#applications + 1) then
        return false
    end

    local moved = table.remove(applications, fromIdx)
    if not moved then
        return false
    end

    local insertIdx = toIdx
    if fromIdx < toIdx then
        insertIdx = toIdx - 1
    end

    if insertIdx < 1 then
        insertIdx = 1
    elseif insertIdx > (#applications + 1) then
        insertIdx = #applications + 1
    end

    table.insert(applications, insertIdx, moved)

    local ids = {}
    for _, app in ipairs(applications) do
        table.insert(ids, app.id)
    end
    dock.pinnedApps = ids
    persistPinnedOrder(ids)

    return true
end

-- =========================================================
-- PAPELERA
-- =========================================================

local function isTrashFull()
    local handle = io.popen(
        'find "' .. TRASH_PATH ..
        '" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null'
    )

    if not handle then
        return false
    end

    local result = handle:read("*a")
    handle:close()

    return result ~= nil and result ~= ""
end

-- =========================================================
-- ICONOS
-- =========================================================

local function applicationIcon(app, width, height)
    local path = app.iconPath

    if path and path:match("%.svg$") then
        return Svg {
            path = path,
            width = width or ICON_SIZE,
            height = height or ICON_SIZE,
        }
    end

    return Svg {
        icon = "application-x-executable",
        width = width or ICON_SIZE,
        height = height or ICON_SIZE,
    }
end

-- =========================================================
-- VENTANAS
-- =========================================================

-- Busca la ventana más recientemente enfocada de una aplicación.
local function findApplicationWindow(app)
    local windows = Hyprland.windowList or {}

    local bestWindow = nil
    local bestHistory = math.huge

    for _, window in ipairs(windows) do
        local isValid =
            window.mapped ~= false
            and window.hidden ~= true

        if isValid and matchesApplication(app, window) then
            local address = window.address

            if type(address) == "string"
                and address:match("^0x[%da-fA-F]+$") then

                local history = tonumber(window.focusHistoryID)
                    or math.huge

                if not bestWindow or history < bestHistory then
                    bestWindow = window
                    bestHistory = history
                end
            end
        end
    end

    return bestWindow
end

-- =========================================================
-- ENFOQUE Y LANZAMIENTO
-- =========================================================

-- Enfoca una ventana concreta mediante su dirección.
local function focusWindow(window)
    if not window or type(window.address) ~= "string" then
        return false
    end

    -- Cambia al workspace donde se encuentra la ventana.
    local workspaceId = window.workspace
        and tonumber(window.workspace.id)

    if workspaceId then
        local ok, err = pcall(function()
            Hyprland.focusWorkspace(workspaceId)
        end)

        if not ok then
            print("[revelation] Error al cambiar de workspace: " .. tostring(err))
        end
    end

    -- Enfoca directamente la ventana mediante su dirección.
    local ok, result = pcall(function()
        return Hyprland.focusWindow(window.address)
    end)

    if not ok then
        print("[revelation] Error al enfocar ventana: " .. tostring(result))
        return false
    end

    return result ~= false
end

-- =========================================================
-- APLICACIONES EN EJECUCIÓN
-- =========================================================

local function getRunningApplications()
    local windows = Hyprland.windowList or {}

    local pinnedCounts = {}
    local unpinnedApplications = {}
    local unpinnedCounts = {}
    local unpinnedOrder = {}

    for _, app in ipairs(applications) do
        pinnedCounts[app.id] = 0
    end

    for _, window in ipairs(windows) do
        local isValid =
            window.mapped ~= false
            and window.hidden ~= true

        if isValid then
            local matchedApp = nil

            for _, app in ipairs(installedApplications) do
                if matchesApplication(app, window) then
                    matchedApp = app
                    break
                end
            end

            if matchedApp then
                local id = matchedApp.id

                if pinnedById[id] then
                    pinnedCounts[id] = (pinnedCounts[id] or 0) + 1
                else
                    if not unpinnedCounts[id] then
                        unpinnedCounts[id] = 0
                        unpinnedApplications[id] = matchedApp

                        table.insert(unpinnedOrder, id)
                    end

                    unpinnedCounts[id] = unpinnedCounts[id] + 1
                end
            end
        end
    end

    return pinnedCounts,
        unpinnedApplications,
        unpinnedCounts,
        unpinnedOrder
end

-- =========================================================
-- BOTÓN DE APLICACIÓN
-- =========================================================

local function dockButton(app, windowCount, dragIndex)
    local isRunning = (windowCount or 0) > 0

    -- Comprueba si existe una ventana de esta aplicación.
    local window = findApplicationWindow(app)

    -- Solo asigna command cuando no hay una ventana que enfocar.
    local command = cleanDesktopExec(app.exec)

    if window then
        command = nil
    end

    return Button {
        width = SLOT_SIZE,
        height = SLOT_SIZE,
        padding = 0,
        color = "transparent",
        hover_color = "transparent",
        pressed_color = "transparent",
        radius = rounding.verylarge or rounding.large or 16,
        dragIndex = dragIndex,
        tooltip = app.name,

        command = command,

        onClick = function()
            if window then
                focusWindow(window)
            end
        end,

        onRightClick = function()
            Input.set("dock-context-app", app.id)
            Menu.toggle("dock-context")
        end,

        Rectangle {
            width = "fill",
            height = "fill",
            color = "transparent",

            applicationIcon(app, "fill", "fill"),

            Row {
                position = "absolute",
                bottom = "0",
                left = "0%",
                width = "fill",
                height = "10",
                justify = "center",
                align = "end",

                Rectangle {
                    width = DOT_SIZE,
                    height = DOT_SIZE,
                    radius = rounding.verylarge or rounding.large or 16,
                    color = isRunning
                        and (colors.accent or "#7fd4ec")
                        or "transparent",
                },
            },
        },
    }
end

-- =========================================================
-- BOTÓN DE LAUNCHER (APPS.SVG)
-- =========================================================

local function launcherButton()
    local icon = resolvePlaceIcon("apps.svg")

    return Button {
        width = SLOT_SIZE,
        height = SLOT_SIZE,
        padding = 0,
        color = "transparent",
        hover_color = "transparent",
        pressed_color = "transparent",
        radius = rounding.verylarge or rounding.large or 16,
        tooltip = "Aplicaciones",

        onClick = function()
            Window.toggle("launcher")
        end,

        Rectangle {
            width = "fill",
            height = "fill",
            color = "transparent",

            Svg {
                path = icon,
                width = "fill",
                height = "fill",
            },
        },
    }
end

-- =========================================================
-- SEPARADOR
-- =========================================================

local function separator()
    return Rectangle {
        width = 2,
        height = "80%",
        color = colors.outline or "#7f7f7f",
    }
end

-- =========================================================
-- PAPELERA
-- =========================================================

local function trashButton()
    local icon = isTrashFull()
        and resolvePlaceIcon("trash-full.svg")
        or resolvePlaceIcon("trash-empty.svg")

    local trashSize = math.floor(SLOT_SIZE * 0.93)

    return Button {
        width = SLOT_SIZE,
        height = SLOT_SIZE,
        padding = 0,
        color = "transparent",
        hover_color = "transparent",
        pressed_color = "transparent",
        radius = rounding.verylarge or rounding.large or 16,
        tooltip = "Papelera",

        command = "dolphin trash:///",

        Row {
            width = "fill",
            height = "fill",
            justify = "center",
            align = "center",

            Svg {
                path = icon,
                width = trashSize,
                height = trashSize,
            },
        },
    }
end

-- =========================================================
-- MÓDULO
-- =========================================================

return {
    name = "dock",

    window = {
        layer = "top",
        anchor = "bottom",
        width = 0,
        height = BASE_HEIGHT + TOOLTIP_SPACE,
        exclusive = dock.exclusive,
        exclusiveHeight = BASE_HEIGHT + DOCK_MARGIN,
        interactive = true,
    },

    render = function()
        local buttons = {}

        local pinnedCounts,
            unpinnedApplications,
            unpinnedCounts,
            unpinnedOrder = getRunningApplications()

        -- Aplicaciones fijadas (arrastrables).
        for idx, app in ipairs(applications) do
            table.insert(
                buttons,
                dockButton(app, pinnedCounts[app.id] or 0, idx)
            )

            if isFinderApp(app) then
                table.insert(buttons, launcherButton())
            end
        end

        -- Aplicaciones abiertas no fijadas.
        if #unpinnedOrder > 0 then
            table.insert(buttons, separator())

            for _, id in ipairs(unpinnedOrder) do
                local app = unpinnedApplications[id]

                if app then
                    loadApplicationIcon(app)

                    table.insert(
                        buttons,
                        dockButton(app, unpinnedCounts[id], nil)
                    )
                end
            end
        end

        -- Papelera.
        table.insert(buttons, separator())
        table.insert(buttons, trashButton())

        return Row {
            width = "fill",
            height = "fill",
            align = "end",

            margin = {
                left = DOCK_MARGIN,
                right = DOCK_MARGIN,
                bottom = DOCK_MARGIN,
            },

            padding = 0,
            justify = "center",

            Rectangle {
                width = "auto",
                height = BASE_HEIGHT,
                color = colors.backgroundDock or "#121214cc",
                radius = rounding.large or 20,
                border_width = dock.borderWidth or dock.border_width or 1,
                border_color = dock.borderColor or dock.border_color or "#ffffff08",
                border_center_color = dock.borderCenterColor or dock.border_center_color or colors.outline or "#7fd4ec38",

                padding = DOCK_PADDING,

                Row {
                    height = "fill",
                    gap = DOCK_GAP,

                    table.unpack(buttons),
                },
            },
        }
    end,
}