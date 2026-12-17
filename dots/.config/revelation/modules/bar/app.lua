-- modules/bar/app.lua

return function()
    local activeApp = "Desktop"

    for _, window in ipairs(Hyprland.windowList or {}) do
        if window.focusHistoryID == 0 then
            activeApp = window.initialClass
                or window.class
                or "Unknown"
            break
        end
    end

    activeApp = activeApp:gsub("^%l", string.upper)

    return Text {
        text = activeApp,
        font = config.font.family.main1,
        size = config.font.pixelSize.normal,
        bold = true,
        color = config.colors.text,
        align = "center",
    }
end