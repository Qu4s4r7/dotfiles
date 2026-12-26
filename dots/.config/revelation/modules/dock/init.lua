-- modules/dock/init.lua
local Apps = require("services.apps")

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

for _, id in ipairs(dock.pinnedApps or {}) do
    if type(id) == "string" then
        local app = Applications.get(id)
        if app then
            Apps.load_icon(app)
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
-- BOTONES DEL DOCK (CON WIDGETS + SERVICES.APPS)
-- =========================================================

local function dockButton(app, windowCount, dragIndex)
    local isRunning = (windowCount or 0) > 0
    local window = Apps.find_window(app)
    local command = window and nil or Apps.clean_exec(app.exec)

    return DockItem.slot {
        size = SLOT_SIZE,
        dragIndex = dragIndex,
        tooltip = app.name,
        command = command,
        onClick = function()
            if window then
                Apps.focus_window(window)
            end
        end,
        onRightClick = function()
            Input.set("dock-context-app", app.id)
            Menu.toggle("dock-context")
        end,
        child = Rectangle {
            width = "fill",
            height = "fill",
            color = "transparent",
            Apps.icon_widget(app, "fill", "fill", ICON_SIZE),
            DockItem.running_dot(isRunning, DOT_SIZE),
        },
    }
end

local function launcherButton()
    local icon = resolvePlaceIcon("apps.svg")

    return DockItem.slot {
        size = SLOT_SIZE,
        tooltip = "Aplicaciones",
        onClick = function()
            Window.toggle("launcher")
        end,
        child = Rectangle {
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

local function trashButton()
    local icon = isTrashFull()
        and resolvePlaceIcon("trash-full.svg")
        or resolvePlaceIcon("trash-empty.svg")
    local trashSize = math.floor(SLOT_SIZE * 0.93)

    return DockItem.slot {
        size = SLOT_SIZE,
        tooltip = "Papelera",
        command = "dolphin trash:///",
        child = Row {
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
            unpinnedOrder = Apps.running_counts(applications, installedApplications, pinnedById)

        for idx, app in ipairs(applications) do
            table.insert(buttons, dockButton(app, pinnedCounts[app.id] or 0, idx))

            if Apps.is_finder(app) then
                table.insert(buttons, launcherButton())
            end
        end

        if #unpinnedOrder > 0 then
            table.insert(buttons, DockItem.separator())

            for _, id in ipairs(unpinnedOrder) do
                local app = unpinnedApplications[id]
                if app then
                    Apps.load_icon(app)
                    table.insert(buttons, dockButton(app, unpinnedCounts[id], nil))
                end
            end
        end

        table.insert(buttons, DockItem.separator())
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