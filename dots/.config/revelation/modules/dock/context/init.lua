-- modules/dock/context/init.lua
local Apps = require("services.apps")

local MENU_W = 220
local PAD = (config.menu and config.menu.padding) or 8
local ROW_W = MENU_W - (PAD * 2)

local function isApplicationPinned(app)
    local ok, result = pcall(function()
        return Applications.isPinned(app.id)
    end)
    if not ok then
        print("[revelation:dock] Error consultando aplicación fijada: " .. tostring(result))
        return false
    end
    return result == true
end

local function togglePinnedApplication(app)
    local pinned = isApplicationPinned(app)
    local ok, result = pcall(function()
        if pinned then
            return Applications.unpin(app.id)
        end
        return Applications.pin(app.id)
    end)
    if not ok then
        print("[revelation:dock] Error modificando aplicaciones fijadas: " .. tostring(result))
        return
    end
    if result then
        print(
            (pinned and "[revelation:dock] Aplicación quitada del dock: "
                or "[revelation:dock] Aplicación fijada al dock: ")
                .. app.name
        )
    end
end

local function menu_action(text, action, opts)
    opts = opts or {}
    return MenuWidget.item {
        text = text,
        action = action,
        width = opts.width or ROW_W,
        height = opts.height or 32,
        padding = opts.padding or 8,
    }
end

local function windowItem(window, index)
    local title = window.title
    if type(title) ~= "string" or title == "" then
        title = window.initialTitle
    end
    if type(title) ~= "string" or title == "" then
        title = "Ventana " .. tostring(index)
    end

    local workspaceName = window.workspace and (window.workspace.name or window.workspace.id)
    local label = "  " .. title
    if workspaceName ~= nil then
        label = label .. "  ·  " .. tostring(workspaceName)
    end

    return menu_action(label, {
        on_click = function()
            Apps.focus_window(window)
        end,
    })
end

return {
    name = "dock-context",

    window = {
        popup = true,
        layer = "overlay",
        anchor = "bottom-left",
        attach = "button",
        offset = { x = 0, y = 6 },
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

        local windows = Apps.windows_for(app)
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

        if windowCount > 0 then
            table.insert(elements, MenuWidget.divider(PAD))
            table.insert(elements, Text {
                text = "VENTANAS ABIERTAS",
                size = config.font.pixelSize.small,
                bold = true,
                color = config.colors.text,
            })

            for index, window in ipairs(windows) do
                table.insert(elements, windowItem(window, index))
            end
        end

        table.insert(elements, MenuWidget.divider(PAD))
        table.insert(elements, menu_action("Abrir nueva ventana", app.exec))
        table.insert(
            elements,
            menu_action(
                pinned and "Quitar del dock" or "Fijar al dock",
                {
                    on_click = function()
                        togglePinnedApplication(app)
                    end,
                }
            )
        )

        if windowCount > 0 then
            table.insert(
                elements,
                menu_action("Cerrar todas las ventanas", {
                    on_click = function()
                        local closed = Apps.close_windows(app)
                        print(
                            "[revelation] Ventanas cerradas: "
                            .. tostring(closed)
                            .. " (" .. (app.name or app.id) .. ")"
                        )
                    end,
                })
            )
        end

        return Column {
            width = MENU_W,
            padding = PAD,
            radius = config.rounding.small,
            background = config.colors.backgroundMenu,
            gap = 4,
            table.unpack(elements),
        }
    end,
}