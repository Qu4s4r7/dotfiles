-- ~/.config/revelation/services/apps.lua
local Apps = {}

local function normalize(value)
    if type(value) ~= "string" then
        return ""
    end

    return value:lower():gsub("[^%w]", "")
end

function Apps.aliases(app)
    local out = {}
    if not app then
        return out
    end

    if app.id then
        local id = app.id:gsub("%.desktop$", "")
        out[#out + 1] = normalize(id)

        local last = id:match("[^%.]+$")
        if last then
            out[#out + 1] = normalize(last)
        end
    end

    if app.name then
        out[#out + 1] = normalize(app.name)
    end

    return out
end

function Apps.matches(app, window)
    if not app or not window then
        return false
    end

    local win_class = normalize(window.initialClass or window.class)
    if win_class == "" then
        return false
    end

    for _, alias in ipairs(Apps.aliases(app)) do
        if alias ~= "" then
            if win_class == alias then
                return true
            end
            if #alias >= 4 and win_class:sub(-#alias) == alias then
                return true
            end
        end
    end

    return false
end

function Apps.is_finder(app)
    if not app then
        return false
    end

    local id = normalize(app.id or "")
    local name = normalize(app.name or "")

    return id:find("finder", 1, true) ~= nil
        or id:find("dolphin", 1, true) ~= nil
        or name == "finder"
end

function Apps.clean_exec(exec)
    if type(exec) ~= "string" then
        return nil
    end

    local cleaned = exec:gsub("%%[fFuUdDnNickvm]", ""):gsub("%s+$", "")
    return cleaned ~= "" and cleaned or nil
end

function Apps.load_icon(app)
    if app and not app.iconPath then
        local ok, path = pcall(function()
            return Applications.icon(app.id)
        end)
        if ok then
            app.iconPath = path
        end
    end
    return app and app.iconPath or nil
end

function Apps.icon_widget(app, width, height, fallback_size)
    local path = app and app.iconPath
    local size = width or height or fallback_size or 32

    if path and path:match("%.svg$") then
        return Svg {
            path = path,
            width = width or size,
            height = height or size,
        }
    end

    return Svg {
        icon = "application-x-executable",
        width = width or size,
        height = height or size,
    }
end

function Apps.windows_for(app)
    local result = {}
    if not app then
        return result
    end

    for _, window in ipairs((Hyprland and Hyprland.windowList) or {}) do
        local valid = window.mapped ~= false
            and window.hidden ~= true
            and type(window.address) == "string"
            and window.address:match("^0x[%da-fA-F]+$")

        if valid and Apps.matches(app, window) then
            table.insert(result, window)
        end
    end

    table.sort(result, function(a, b)
        local a_hist = tonumber(a.focusHistoryID) or math.huge
        local b_hist = tonumber(b.focusHistoryID) or math.huge
        return a_hist < b_hist
    end)

    return result
end

function Apps.find_window(app)
    local windows = Apps.windows_for(app)
    return windows[1]
end

function Apps.focus_window(window)
    if not window or type(window.address) ~= "string"
        or not window.address:match("^0x[%da-fA-F]+$") then
        return false
    end

    local ws_id = window.workspace and tonumber(window.workspace.id)
    if ws_id then
        local ok, err = pcall(function()
            Hyprland.focusWorkspace(ws_id)
        end)
        if not ok then
            print("[revelation] Error al cambiar de workspace: " .. tostring(err))
        end
    end

    local ok, res = pcall(function()
        return Hyprland.focusWindow(window.address)
    end)
    if not ok then
        print("[revelation] Error al enfocar ventana: " .. tostring(res))
        return false
    end

    return res ~= false
end

function Apps.close_windows(app)
    local windows = Apps.windows_for(app)
    for _, window in ipairs(windows) do
        os.execute(
            "hyprctl dispatch closewindow address:"
            .. window.address
            .. " >/dev/null 2>&1"
        )
    end
    return #windows
end

function Apps.running_counts(pinned_apps, installed_apps, pinned_by_id)
    local windows = (Hyprland and Hyprland.windowList) or {}
    local pinned_counts = {}
    local unpinned_apps = {}
    local unpinned_counts = {}
    local unpinned_order = {}

    for _, app in ipairs(pinned_apps or {}) do
        pinned_counts[app.id] = 0
    end

    for _, win in ipairs(windows) do
        local valid = win.mapped ~= false and win.hidden ~= true
        if valid then
            local matched
            for _, app in ipairs(installed_apps or {}) do
                if Apps.matches(app, win) then
                    matched = app
                    break
                end
            end

            if matched then
                local id = matched.id
                if pinned_by_id and pinned_by_id[id] then
                    pinned_counts[id] = (pinned_counts[id] or 0) + 1
                else
                    if not unpinned_counts[id] then
                        unpinned_counts[id] = 0
                        unpinned_apps[id] = matched
                        unpinned_order[#unpinned_order + 1] = id
                    end
                    unpinned_counts[id] = unpinned_counts[id] + 1
                end
            end
        end
    end

    return pinned_counts, unpinned_apps, unpinned_counts, unpinned_order
end

return Apps