-- ~/.config/revelation/widgets/init.lua
local aliases = {
    button = "bar_button",
    menu = "menu_item",
    dock = "dock_item",
    settings = "settings_card",

}

local globals = {
    BarButton = "bar_button",
    MenuWidget = "menu_item",
    DockItem = "dock_item",
    Surface = "surface",
    Tiles = "tiles",
    SettingsCard = "settings_card",
    TrafficLights = "traffic_lights",
}

local registry = {}

local function load_widget(key)
    local file = aliases[key] or key
    if registry[file] then
        return registry[file]
    end
    local ok, mod = pcall(require, "widgets." .. file)
    if not ok then
        print("[revelation:widgets] No se pudo cargar `" .. file .. "`: " .. tostring(mod))
        return nil
    end
    registry[file] = mod
    registry[key] = mod
    return mod
end

for global_name, file in pairs(globals) do
    _G[global_name] = load_widget(file)
end

return setmetatable(registry, {
    __index = function(_, name)
        return load_widget(name)
    end,
    __call = function(_, name)
        return load_widget(name)
    end,
})