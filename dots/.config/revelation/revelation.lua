-- revelation.lua
-- Archivo principal de configuración.
-- Registra todas las ventanas y módulos de revelation.

-- 1. Widgets y servicios base antes de los módulos
require("widgets")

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
local lock = require("modules.lock")
local notificationPopup = require("modules.notificationPopup")
local settings = require("modules.settings")
local about = require("modules.settings.about")

-- Identificadores de los módulos.
background.name = "background"
bar.name = "bar"
menu.name = menu.name or "info-menu"
lock.name = lock.name or "lock"
settings.name = "settings"
about.name = "about"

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
    lock,
    settings,
    about,
}