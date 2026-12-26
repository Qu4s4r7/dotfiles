-- modules/settings/init.lua
local function cfg_path()
  local xdg = os.getenv("XDG_CONFIG_HOME")
  local base = (xdg and xdg ~= "") and xdg or (os.getenv("HOME") .. "/.config")
  return base .. "/revelation/config.json"
end

local function shell_quote(s)
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function normalize_hex(color, fallback)
  if type(color) ~= "string" or color == "" then return fallback end
  local hex = color:gsub("^#", "")
  if #hex == 6 then return "#" .. hex .. "ff" end
  if #hex == 8 then return "#" .. hex end
  return fallback
end

local function encode_json(val, indent)
  indent = indent or 0
  local pad = string.rep("  ", indent)
  local inner = string.rep("  ", indent + 1)
  local t = type(val)
  if t == "string" then return string.format("%q", val) end
  if t == "number" or t == "boolean" then return tostring(val) end
  if t ~= "table" then return "null" end

  if #val > 0 then
    local out = {}
    for i, v in ipairs(val) do out[i] = inner .. encode_json(v, indent + 1) end
    return "[\n" .. table.concat(out, ",\n") .. "\n" .. pad .. "]"
  end

  local keys, out = {}, {}
  for k in pairs(val) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    out[#out + 1] = inner .. string.format("%q", tostring(k)) .. ": " .. encode_json(val[k], indent + 1)
  end
  return "{\n" .. table.concat(out, ",\n") .. "\n" .. pad .. "}"
end

local function ensure_path(tbl, keys)
  local cur = tbl
  for _, k in ipairs(keys) do
    cur[k] = cur[k] or {}
    cur = cur[k]
  end
  return cur
end

local function ensure_input(id, val)
  if not Input.has(id) then Input.set(id, tostring(val or "")) end
end

local function file_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local function load_tab_module(name)
  local ok, mod = pcall(require, "modules.settings." .. name)
  if ok and type(mod) == "table" then
    return mod
  end
  local base = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/revelation/modules/settings/" .. name .. ".lua"
  if file_exists(base) then
    local ok2, mod2 = pcall(dofile, base)
    if ok2 and type(mod2) == "table" then
      return mod2
    end
  end
  return nil
end

local TAB_MODULES = {
  wifi = load_tab_module("wifi"),
  bluetooth = load_tab_module("bluetooth"),
  hyprland = load_tab_module("hyprland"),
}

local SECTIONS = {
  { id = "wifi",       label = "Wi-Fi",             icon = "wifi.svg",       badge = "W", badge_bg = "#0a84ffff", summary = "Manage wireless networks, auto-join settings, and connection status." },
  { id = "bluetooth",  label = "Bluetooth",         icon = "bluetooth.svg",  badge = "B", badge_bg = "#0a84ffff", summary = "Pair audio gear, keyboards, and nearby devices." },
  { id = "network",    label = "Red",               icon = "network.svg",    badge = "R", badge_bg = "#0a84ffff", summary = "Configure interfaces, IP addresses, DNS, and routing." },
  { id = "vpn",        label = "VPN",               icon = "vpn.svg",        badge = "V", badge_bg = "#32ade6ff", summary = "Manage WireGuard, OpenVPN profiles, and tunnel routing." },
  { id = "battery",    label = "Batería",           icon = "battery.svg",    badge = "E", badge_bg = "#30d158ff", summary = "Monitor charge state, health, and power profiles." },
  { id = "general",    label = "General",           icon = "general.svg",    badge = "G", badge_bg = "#8e8e93ff", summary = "Manage your overall setup and preferences for Revelation, such as weather, fonts, and system info." },
  { id = "hyprland",   label = "Hyprland",          icon = "general.svg",    badge = "H", badge_bg = "#00b4d8ff", summary = "Configure monitor rules, gaps, borders, blur, animations, input, and live hyprctl overrides." },
  { id = "appearance", label = "Aspecto",           icon = "appearance.svg", badge = "A", badge_bg = "#1c1c1eff", summary = "Customize icon themes, accent colors, and corner rounding." },
  { id = "menubar",    label = "Barra de menús",    icon = "menubar.svg",    badge = "M", badge_bg = "#636366ff", summary = "Adjust menu bar height, spacing, radius, and padding." },
  { id = "dock",       label = "Escritorio y Dock", icon = "dock.svg",       badge = "D", badge_bg = "#5e5ce6ff", summary = "Configure dock magnification, height, and workspace behavior." },
  { id = "wallpaper",  label = "Fondo de pantalla", icon = "wallpaper.svg",  badge = "P", badge_bg = "#bf5af2ff", summary = "Choose wallpaper paths, scaling modes, and rotation." },
  { id = "displays",   label = "Pantallas",         icon = "displays.svg",   badge = "S", badge_bg = "#0a84ffff", summary = "Arrange monitors, resolutions, refresh rates, and primary outputs." },
}

local SECTION_MAP = {}
for _, s in ipairs(SECTIONS) do SECTION_MAP[s.id] = s end

local active_tab = "general"
local history = { "general" }
local history_idx = 1
local status_msg = ""
local icon_cache = {}

local function get_section(id)
  return SECTION_MAP[id] or SECTION_MAP.general
end

local function set_tab(id, push)
  active_tab = id
  if not push then return end
  while #history > history_idx do table.remove(history) end
  if history[#history] ~= id then
    history[#history + 1] = id
    history_idx = #history
  end
end

local function step_history(delta)
  local next_idx = history_idx + delta
  if next_idx >= 1 and next_idx <= #history then
    history_idx = next_idx
    active_tab = history[history_idx]
  end
end

local function resolve_icon_path(icon_file)
  if not icon_file or icon_file == "" then return nil end

  local theme = (config and config.appearance and config.appearance.icons) or "RevelationLight"
  local key = theme .. ":" .. icon_file
  if icon_cache[key] ~= nil then
    return icon_cache[key] ~= false and icon_cache[key] or nil
  end

  local home = os.getenv("HOME") or ""
  local xdg_data = os.getenv("XDG_DATA_HOME")
  local data_base = (xdg_data and xdg_data ~= "") and xdg_data or (home .. "/.local/share")

  local candidates = {
    data_base .. "/icons/" .. theme .. "/preferences/" .. icon_file,
    data_base .. "/icons/" .. theme .. "/apps/" .. icon_file,
    home .. "/.config/revelation/assets/icons/settings/" .. icon_file,
    "assets/icons/settings/" .. icon_file,
  }

  for _, p in ipairs(candidates) do
    if file_exists(p) then
      icon_cache[key] = p
      return p
    end
  end

  icon_cache[key] = false
  return nil
end

local function icon_widget(sec, size, radius)
  local path = resolve_icon_path(sec.icon)
  if path and type(Svg) == "function" then
    return Svg { path = path, width = size, height = size }
  end
  return Column {
    width = size, height = size, radius = radius or 5,
    align = "center", justify = "center", background = sec.badge_bg or "#48484aff",
    Text { text = sec.badge or "?", size = math.max(10, math.floor(size * 0.52)), bold = true, color = "#ffffffff" },
  }
end

local INPUT_BINDINGS = {
  { id = "cfg_icons",           path = { "appearance", "icons" } },
  { id = "cfg_wallpaper",       path = { "background", "wallpaper" } },
  { id = "cfg_accent",          path = { "colors", "accent" } },
  { id = "cfg_city",            path = { "datetime", "weather", "city" } },
  { id = "cfg_font_main",       path = { "font", "family", "main" } },
  { id = "cfg_vpn_profile",     path = { "vpn", "profile" } },
  { id = "cfg_display_primary", path = { "displays", "primary" } },
}

local function save_config()
  local data = config
  for _, b in ipairs(INPUT_BINDINGS) do
    local val = Input.get(b.id)
    if val ~= "" then
      local parent = ensure_path(data, { table.unpack(b.path, 1, #b.path - 1) })
      parent[b.path[#b.path]] = val
    end
  end

  local target = cfg_path()
  local tmp = target .. ".tmp"
  local f, err = io.open(tmp, "w")
  if not f then
    status_msg = "Error al escribir"
    print("[settings] error escribiendo tmp: " .. tostring(err))
    return
  end
  f:write(encode_json(data, 0) .. "\n")
  f:close()

  if os.execute("mv " .. shell_quote(tmp) .. " " .. shell_quote(target)) then
    icon_cache = {}
    status_msg = "Guardado"
  else
    status_msg = "Error al mover config"
  end
end

local UI = {}

function UI.h_div(color)
  return Column { width = "fill", height = 1, background = color or "#ffffff14" }
end

function UI.v_div(color)
  return Column { width = 1, height = "fill", background = color or "#ffffff18" }
end

function UI.card(rows)
  local items = {}
  for i, r in ipairs(rows) do
    if i > 1 then items[#items + 1] = UI.h_div() end
    items[#items + 1] = r
  end
  return Column {
    width = "fill", gap = 0, radius = 12,
    background = "#262629e6", border_color = "#ffffff18", border_width = 1, align = "start",
    children = items,
  }
end

function UI.info(label, value)
  return Row {
    width = "fill", padding = { top = 11, bottom = 11, left = 14, right = 14 },
    gap = 12, align = "center", justify = "space-between",
    Text { text = label, size = 13, color = "#f5f5f7ff" },
    Text { text = tostring(value or "—"), size = 13, color = "#98989dff" },
  }
end

function UI.field(label, id, placeholder, val)
  ensure_input(id, val)
  return Row {
    width = "fill", padding = { top = 8, bottom = 8, left = 14, right = 14 },
    gap = 12, align = "center", justify = "start",
    Text { text = label, width = 135, size = 13, color = "#f5f5f7ff" },
    TextField {
      id = id, width = "fill", height = 30, placeholder = placeholder,
      background = "#1a1a1cff", border_color = "#ffffff24",
      text_color = "#f5f5f7ff", placeholder_color = "#8e8e93ff",
    },
  }
end

function UI.slider(id, label, val, min_v, max_v, step_v, accent, on_set)
  return Row {
    width = "fill", padding = { top = 10, bottom = 10, left = 14, right = 14 },
    gap = 12, align = "center", justify = "start",
    Text { text = label, width = 175, size = 13, color = "#f5f5f7ff" },
    Slider {
      id = id, width = "fill", min = min_v, max = max_v, step = step_v, value = val,
      track_color = "#ffffff24", active_color = accent, thumb_color = "#ffffffff",
      on_change = on_set,
    },
  }
end

function UI.switch(id, label, val, accent, on_set)
  return Row {
    width = "fill", padding = { top = 10, bottom = 10, left = 14, right = 14 },
    gap = 12, align = "center", justify = "space-between",
    Text { text = label, size = 13, color = "#f5f5f7ff" },
    Switch { id = id, value = val, active_color = accent, inactive_color = "#ffffff28", on_change = on_set },
  }
end

function UI.nav(target_tab, label)
  return Button {
    width = "fill", height = 44, padding = 0, radius = 0, text_align = "left",
    color = "#00000000", hover_color = "#ffffff10",
    on_click = function() set_tab(target_tab, true) end,
    children = {
      Row {
        width = "fill", height = "fill", padding = { top = 0, bottom = 0, left = 14, right = 14 },
        align = "center", justify = "space-between",
        Row { gap = 10, align = "center", icon_widget(get_section(target_tab), 22, 5), Text { text = label, size = 13, color = "#f5f5f7ff" } },
        Text { text = ">", size = 13, color = "#8e8e93ff" },
      },
    },
  }
end

local function build_tab_context(accent)
  local font_cfg = config.font or {}
  return {
    colors = config.colors or {},
    rounding = config.rounding or {},
    font_sizes = font_cfg.pixelSize or {},
    font_family = font_cfg.family and font_cfg.family.main or nil,
    accent = accent,
    UI = UI,
  }
end

local SECTION_VIEWS = {
  wifi = function(accent)
    local mod = TAB_MODULES.wifi
    if mod and type(mod.render) == "function" then
      return mod.render(build_tab_context(accent))
    end
    return { UI.card({ UI.info("Wi-Fi", "Módulo wifi.lua no disponible") }) }
  end,
  bluetooth = function(accent)
    local mod = TAB_MODULES.bluetooth
    if mod and type(mod.render) == "function" then
      return mod.render(build_tab_context(accent))
    end
    return { UI.card({ UI.info("Bluetooth", "Módulo bluetooth.lua no disponible") }) }
  end,
  hyprland = function(accent)
    local mod = TAB_MODULES.hyprland
    if mod and type(mod.render) == "function" then
      return mod.render(build_tab_context(accent))
    end
    return { UI.card({ UI.info("Hyprland", "Módulo hyprland.lua no disponible") }) }
  end,
  network = function()
    local net = (Network and Network.snapshot and Network.snapshot()) or {}
    return { UI.card({
      UI.info("Interfaz activa", net.interface or "Pendiente"),
      UI.info("IPv4", net.ip or "Pendiente"),
      UI.info("DNS / Gateway", "Pendiente de implementar"),
    }) }
  end,
  vpn = function(accent)
    local vpn = ensure_path(config, { "vpn" })
    return { UI.card({
      UI.switch("sw_vpn", "Conectar VPN", vpn.enabled == true, accent, function(ch) vpn.enabled = ch end),
      UI.field("Perfil", "cfg_vpn_profile", "wg0 / oficina", vpn.profile or ""),
      UI.info("Estado", "Pendiente de implementar"),
    }) }
  end,
  battery = function()
    local bat = (Battery and Battery.snapshot and Battery.snapshot()) or {}
    local pct = bat.percentage and (tostring(math.floor(bat.percentage)) .. "%") or "Pendiente"
    return { UI.card({
      UI.info("Nivel", pct),
      UI.info("Estado", bat.status or "Pendiente"),
      UI.info("Perfil de energía", "Pendiente de implementar"),
    }) }
  end,
  general = function(accent)
    local sys = System or {}
    local weather = ensure_path(config, { "datetime", "weather" })
    local fam = ensure_path(config, { "font", "family" })
    return {
      UI.card({
        UI.nav("hyprland", "Configuración de Hyprland"),
        UI.nav("general", "Acerca de este equipo"),
        UI.nav("appearance", "Aspecto"),
        UI.nav("displays", "Pantallas"),
      }),
      UI.card({
        UI.info("Modelo", sys.model or "IdeaPad 3 15ALC6"),
        UI.field("Ciudad (clima)", "cfg_city", "Ibagué", weather.city or "Ibagué"),
        UI.field("Fuente principal", "cfg_font_main", "Inter", fam.main or "Inter"),
        UI.switch("sw_weather", "Mostrar clima", weather.enabled ~= false, accent, function(ch) weather.enabled = ch end),
      }),
    }
  end,
  appearance = function(accent)
    local app = ensure_path(config, { "appearance" })
    local cols = ensure_path(config, { "colors" })
    local icon = ensure_path(config, { "icon" })
    local rnd = ensure_path(config, { "rounding" })
    local icon_sz = icon.size or 18
    local rad = rnd.normal or 15
    return { UI.card({
      UI.field("Tema de iconos", "cfg_icons", "RevelationLight", app.icons or "RevelationLight"),
      UI.field("Color acento", "cfg_accent", "#7aa2f7", cols.accent or accent),
      UI.slider("s_icon_sz", "Iconos (" .. math.floor(icon_sz) .. "px)", icon_sz, 14, 36, 1, accent, function(v) icon.size = math.floor(v) end),
      UI.slider("s_rad_norm", "Redondeo (" .. math.floor(rad) .. "px)", rad, 0, 28, 1, accent, function(v) rnd.normal = math.floor(v) end),
    }) }
  end,
  menubar = function(accent)
    local bar = ensure_path(config, { "bar" })
    local sliders = {
      { "s_bar_h",   "Alto",       "height",  26, 20, 64, 1 },
      { "s_bar_r",   "Radio",      "radius",   0,  0, 28, 1 },
      { "s_bar_gap", "Separación", "gap",     10,  0, 32, 1 },
      { "s_bar_pad", "Padding",    "padding", 10,  0, 32, 1 },
    }
    local rows = {}
    for _, s in ipairs(sliders) do
      local v = bar[s[3]] or s[4]
      rows[#rows + 1] = UI.slider(s[1], s[2] .. " (" .. math.floor(v) .. "px)", v, s[5], s[6], s[7], accent, function(nv) bar[s[3]] = math.floor(nv) end)
    end
    return { UI.card(rows) }
  end,
  dock = function(accent)
    local dock = ensure_path(config, { "dock" })
    local mag = ensure_path(dock, { "magnification" })
    local scale = mag.scale or 1.6
    local dh = dock.height or 80
    return { UI.card({
      UI.switch("sw_mag", "Magnificación activa", mag.enabled or false, accent, function(ch) mag.enabled = ch end),
      UI.slider("s_mag_scale", string.format("Escala (%.1fx)", scale), scale, 1.0, 2.5, 0.1, accent, function(v) mag.scale = tonumber(string.format("%.1f", v)) end),
      UI.slider("s_dock_h", "Alto del dock (" .. math.floor(dh) .. "px)", dh, 48, 140, 2, accent, function(v) dock.height = math.floor(v) end),
      UI.info("Workspaces (0-9)", "Pendiente de implementar"),
    }) }
  end,
  wallpaper = function()
    local bg = ensure_path(config, { "background" })
    return { UI.card({
      UI.field("Wallpaper", "cfg_wallpaper", "~/Downloads/wall-08.jpg", bg.wallpaper or "~/Downloads/wall-08.jpg"),
      UI.info("Galería / rotación", "Pendiente de implementar"),
    }) }
  end,
  displays = function()
    local disp = ensure_path(config, { "displays" })
    return { UI.card({
      UI.field("Salida principal", "cfg_display_primary", "eDP-1 / HDMI-A-1", disp.primary or ""),
      UI.info("Interno (eDP-1)", "1920x1080@60Hz (pendiente sync)"),
      UI.info("Externo (HDMI-A-1)", "1920x1080@100Hz (pendiente sync)"),
    }) }
  end,
}

local function sidebar_item(sec, selected, accent)
  return Button {
    width = "fill", height = 34, padding = 0, radius = 8, text_align = "left",
    color = selected and accent or "#00000000", hover_color = selected and accent or "#ffffff12",
    on_click = function() set_tab(sec.id, true) end,
    children = {
      Row {
        width = "fill", height = "fill", justify = "start", align = "center", gap = 9,
        padding = { top = 0, bottom = 0, left = 8, right = 10 },
        icon_widget(sec, 20, 5),
        Text { text = sec.label, size = 13, bold = selected, color = "#ffffffff" },
      },
    },
  }
end

local function render_content(sec, accent)
  local children = {
    Column {
      width = "fill", padding = { top = 22, bottom = 20, left = 24, right = 24 }, gap = 8, radius = 12,
      background = "#262629e6", border_color = "#ffffff18", border_width = 1, align = "center", justify = "center",
      icon_widget(sec, 58, 14),
      Text { text = sec.label, size = 22, bold = true, color = "#f5f5f7ff" },
      Text { text = sec.summary, size = 12, color = "#a1a1a6ff", text_align = "center", wrap = true },
    },
  }
  local view = SECTION_VIEWS[sec.id] or SECTION_VIEWS.general
  for _, block in ipairs(view(accent)) do children[#children + 1] = block end
  return Column { width = "fill", gap = 14, align = "start", children = children }
end

return {
  name = "settings",
  window = {
    kind = "toplevel",
    app_id = "revelation-settings",
    title = "Ajustes de Revelation",
    decorations = false,
    open = false,
    width = 900,
    height = 800,
    interactive = true,
    live = false,
  },

  on_key = function(key)
    local mod = TAB_MODULES[active_tab]
    if mod and type(mod.on_key) == "function" and mod.on_key(key) then
      return
    end
    if key == "Escape" then Window.close("settings") end
  end,

  render = function()
    local accent = normalize_hex(config.colors and config.colors.accent, "#0a84ffff")
    ensure_input("settings_search", "")
    local query = string.lower(Input.get("settings_search") or "")
    local current_sec = get_section(active_tab)

    local sidebar_rows = {}
    for _, sec in ipairs(SECTIONS) do
      if query == "" or string.find(string.lower(sec.label), query, 1, true) then
        sidebar_rows[#sidebar_rows + 1] = sidebar_item(sec, sec.id == active_tab, accent)
      end
    end

    return Row {
      width = "fill", height = "fill", radius = 12,
      background = "#1e1e20f2", border_color = "#ffffff22", border_width = 1,
      clip = true, align = "start", justify = "start",

      -- Barra lateral izquierda
      Column {
        width = 236, height = "fill", padding = 20, gap = 14,
        background = "#2b2b2ee6", align = "start",
        TrafficLights.row {
          window = "settings",
          size = 15,
          gap = 8,
        },
        TextField { id = "settings_search", width = "fill", height = 30, placeholder = "Search", background = "#ffffff18", border_color = "#ffffff14", text_color = "#f5f5f7ff", placeholder_color = "#a1a1a6ff" },
        Row {
          width = "fill", padding = { top = 4, bottom = 6, left = 4, right = 4 }, gap = 10, align = "center",
          Column { width = 38, height = 38, radius = 999, align = "center", justify = "center", background = accent, Text { text = "Q", size = 15, bold = true, color = "#ffffffff" } },
          Column {
            gap = 1, align = "start",
            Text { text = (config.user and config.user.name) or "Cristian Machado", size = 13, bold = true, color = "#f5f5f7ff" },
            Text { text = (System and System.desktop) or "Revelation Shell", size = 11, color = "#a1a1a6ff" },
          },
        },
        ScrollView { id = "settings_sidebar_scroll", width = "fill", height = "fill", child = Column { width = "fill", gap = 3, align = "start", children = sidebar_rows } },
      },

      UI.v_div("#ffffff18"),

      -- Panel derecho
      Column {
        width = "fill", height = "fill", background = "#18181af2", align = "start",
        Row {
          width = "fill", height = 52, padding = { top = 0, bottom = 0, left = 18, right = 18 }, gap = 10, align = "center",
          Row {
            gap = 0, padding = { top = 2, bottom = 2, left = 4, right = 4 }, radius = 999, background = "#ffffff18", align = "center",
            Button { text = "<", width = 28, height = 24, padding = 0, radius = 999, color = "#00000000", hover_color = "#ffffff18", text_color = "#e5e5e7ff", on_click = function() step_history(-1) end },
            Column { width = 1, height = 14, background = "#ffffff26" },
            Button { text = ">", width = 28, height = 24, padding = 0, radius = 999, color = "#00000000", hover_color = "#ffffff18", text_color = "#e5e5e7ff", on_click = function() step_history(1) end },
          },
          Text { text = current_sec.label, size = 15, bold = true, color = "#f5f5f7ff" },
        },
        UI.h_div("#ffffff12"),
        ScrollView { id = "settings_content_scroll", width = "fill", height = "fill", padding = 18, child = render_content(current_sec, accent) },
        UI.h_div("#ffffff12"),
        Row {
          width = "fill", padding = { top = 10, bottom = 10, left = 18, right = 18 }, gap = 10, align = "center",
          Text { text = status_msg, size = 12, color = "#a1a1a6ff" },
          Spacer {},
          Button { text = "Guardar y recargar", padding = 8, radius = 8, color = accent, text_color = "#ffffffff", on_click = save_config },
        },
      },
    }
  end,
}