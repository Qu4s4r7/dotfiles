-- revelation.lua
-- Archivo principal de configuración.
-- Registra todas las ventanas y módulos de revelation.

local background = require("modules.background")
local bar = require("modules.bar")
local menu = require("modules.bar.menu")
local toolMenu = require("modules.bar.toolMenu")
local networkMenu = require("modules.bar.networkMenu")
local bluetoothMenu = require("modules.bar.bluetoothMenu")
local notificationMenu = require("modules.bar.notificationMenu")
local controlCenter = require("modules.controlCenter")
local dock = require("modules.dock")
local dockContext = require("modules.dock.context")
local launcher = require("modules.launcher")
local notificationPopup = require("modules.notificationPopup")

-- Identificadores de los módulos.
background.name = "background"
bar.name = "bar"
menu.name = menu.name or "info-menu"

return {
    background,
    bar,
    menu,
    toolMenu,
    networkMenu,
    bluetoothMenu,
    notificationMenu,
    notificationPopup,
    controlCenter,
    dock,
    dockContext,
    launcher,
}