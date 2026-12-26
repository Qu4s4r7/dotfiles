-- modules/settings/hyprland.lua
local M = {}

local DEFAULTS = {
  monitor = {
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "1",
  },
  general = {
    gaps_in = 7,
    gaps_out = 8,
    gaps_workspaces = 50,
    border_size = 2,
    active_border = "rgba(44464f77)",
    inactive_border = "rgba(1a1b2033)",
    resize_on_border = true,
    no_focus_fallback = true,
    allow_tearing = true,
    snap_enabled = true,
    window_gap = 4,
    monitor_gap = 5,
    respect_gaps = true,
  },
  decoration = {
    rounding_power = 3,
    rounding = 18,
    dim_inactive = true,
    dim_strength = 0.025,
    dim_special = 0.07,
    blur_enabled = true,
    blur_size = 3,
    blur_passes = 2,
    blur_contrast = 0.89,
    blur_vibrancy = 0.2,
    blur_brightness = 1,
    blur_popups = true,
    shadow_enabled = true,
    shadow_range = 18,
    shadow_color = "rgba(00000020)",
  },
  animations = {
    enabled = true,
    windows_in_speed = 3,
    windows_out_speed = 2,
    windows_move_speed = 3,
    workspaces_speed = 7,
  },
  dwindle = {
    preserve_split = true,
    smart_split = false,
    smart_resizing = false,
  },
  input = {
    kb_layout = "latam",
    numlock_by_default = true,
    repeat_delay = 250,
    repeat_rate = 35,
    follow_mouse = 1,
    natural_scroll = true,
    disable_while_typing = true,
    clickfinger_behavior = true,
    scroll_factor = 0.7,
  },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgba(121318FF)",
    vrr = 0,
    allow_session_lock_restore = true,
    session_lock_xray = true,
    focus_on_activate = true,
  },
  xwayland = {
    force_zero_scaling = true,
  },
}

local state = nil
local seeded = false
local status_msg = ""

local function config_dir()
  local xdg = os.getenv("XDG_CONFIG_HOME")
  local base = (xdg and xdg ~= "") and xdg or ((os.getenv("HOME") or "") .. "/.config")
  return base .. "/revelation"
end

local function json_path()
  return config_dir() .. "/hyprland.json"
end

local function lua_override_path()
  return config_dir() .. "/hyprland_override.lua"
end

local function shell_quote(s)
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function deep_copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = deep_copy(v) end
  return out
end

local function merge_defaults(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" then
      dst[k] = type(dst[k]) == "table" and dst[k] or {}
      merge_defaults(dst[k], v)
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
end

local function encode_json(val, indent)
  indent = indent or 0
  local pad = string.rep("  ", indent)
  local inner = string.rep("  ", indent + 1)
  local t = type(val)
  if t == "string" then return string.format("%q", val) end
  if t == "number" or t == "boolean" then return tostring(val) end
  if t ~= "table" then return "null" end
  local keys, out = {}, {}
  for k in pairs(val) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    out[#out + 1] = inner .. string.format("%q", tostring(k)) .. ": " .. encode_json(val[k], indent + 1)
  end
  return "{\n" .. table.concat(out, ",\n") .. "\n" .. pad .. "}"
end

local function load_state()
  if state then return state end
  state = deep_copy(DEFAULTS)
  local f = io.open(json_path(), "r")
  if f then
    local raw = f:read("*a") or ""
    f:close()
    -- Parser ligero para JSON generado por encode_json (fallback seguro)
    local ok, decoded = pcall(function()
      if type(Json) == "table" and type(Json.decode) == "function" then
        return Json.decode(raw)
      end
      return nil
    end)
    if ok and type(decoded) == "table" then
      merge_defaults(decoded, DEFAULTS)
      state = decoded
    end
  end
  return state
end

local function ensure_input(id, val)
  if not Input.has(id) then
    Input.set(id, tostring(val or ""))
  end
end

local function seed_inputs(st)
  if seeded then return end
  seeded = true
  local map = {
    hl_mon_out     = st.monitor.output,
    hl_mon_mode    = st.monitor.mode,
    hl_mon_pos     = st.monitor.position,
    hl_mon_scale   = st.monitor.scale,
    hl_border_act  = st.general.active_border,
    hl_border_in   = st.general.inactive_border,
    hl_kb_layout   = st.input.kb_layout,
    hl_bg_color    = st.misc.background_color,
    hl_sh_color    = st.decoration.shadow_color,
  }
  for id, v in pairs(map) do
    ensure_input(id, v)
  end
end

local function read_inputs(st)
  st.monitor.output        = Input.get("hl_mon_out") or st.monitor.output
  st.monitor.mode          = Input.get("hl_mon_mode") or st.monitor.mode
  st.monitor.position        = Input.get("hl_mon_pos") or st.monitor.position
  st.monitor.scale           = Input.get("hl_mon_scale") or st.monitor.scale
  st.general.active_border   = Input.get("hl_border_act") or st.general.active_border
  st.general.inactive_border = Input.get("hl_border_in") or st.general.inactive_border
  st.input.kb_layout         = Input.get("hl_kb_layout") or st.input.kb_layout
  st.misc.background_color   = Input.get("hl_bg_color") or st.misc.background_color
  st.decoration.shadow_color = Input.get("hl_sh_color") or st.decoration.shadow_color
end

local function write_atomic(path, content)
  local tmp = path .. ".tmp"
  local f, err = io.open(tmp, "w")
  if not f then return false, err end
  f:write(content)
  f:close()
  return os.execute("mv " .. shell_quote(tmp) .. " " .. shell_quote(path))
end

local function apply_hyprctl(st)
  local cmds = {
    string.format("hyprctl keyword general:gaps_in %d", st.general.gaps_in),
    string.format("hyprctl keyword general:gaps_out %d", st.general.gaps_out),
    string.format("hyprctl keyword general:gaps_workspaces %d", st.general.gaps_workspaces),
    string.format("hyprctl keyword general:border_size %d", st.general.border_size),
    string.format("hyprctl keyword general:col.active_border %s", shell_quote(st.general.active_border)),
    string.format("hyprctl keyword general:col.inactive_border %s", shell_quote(st.general.inactive_border)),
    string.format("hyprctl keyword general:resize_on_border %s", st.general.resize_on_border and "true" or "false"),
    string.format("hyprctl keyword general:allow_tearing %s", st.general.allow_tearing and "true" or "false"),
    string.format("hyprctl keyword decoration:rounding %d", st.decoration.rounding),
    string.format("hyprctl keyword decoration:rounding_power %d", st.decoration.rounding_power),
    string.format("hyprctl keyword decoration:blur:enabled %s", st.decoration.blur_enabled and "true" or "false"),
    string.format("hyprctl keyword decoration:blur:size %d", st.decoration.blur_size),
    string.format("hyprctl keyword decoration:blur:passes %d", st.decoration.blur_passes),
    string.format("hyprctl keyword decoration:blur:contrast %.2f", st.decoration.blur_contrast),
    string.format("hyprctl keyword decoration:blur:vibrancy %.2f", st.decoration.blur_vibrancy),
    string.format("hyprctl keyword decoration:blur:brightness %.2f", st.decoration.blur_brightness),
    string.format("hyprctl keyword decoration:shadow:enabled %s", st.decoration.shadow_enabled and "true" or "false"),
    string.format("hyprctl keyword decoration:shadow:range %d", st.decoration.shadow_range),
    string.format("hyprctl keyword decoration:dim_inactive %s", st.decoration.dim_inactive and "true" or "false"),
    string.format("hyprctl keyword decoration:dim_strength %.3f", st.decoration.dim_strength),
    string.format("hyprctl keyword animations:enabled %s", st.animations.enabled and "true" or "false"),
    string.format("hyprctl keyword input:kb_layout %s", shell_quote(st.input.kb_layout)),
    string.format("hyprctl keyword input:repeat_delay %d", st.input.repeat_delay),
    string.format("hyprctl keyword input:repeat_rate %d", st.input.repeat_rate),
    string.format("hyprctl keyword input:follow_mouse %d", st.input.follow_mouse),
    string.format("hyprctl keyword input:touchpad:natural_scroll %s", st.input.natural_scroll and "true" or "false"),
    string.format("hyprctl keyword input:touchpad:scroll_factor %.2f", st.input.scroll_factor),
    string.format("hyprctl keyword misc:vrr %d", st.misc.vrr),
  }
  os.execute("(" .. table.concat(cmds, "; ") .. ") >/dev/null 2>&1 &")
end

local function save_and_apply(apply_live)
  local st = load_state()
  read_inputs(st)

  local ok_json = write_atomic(json_path(), encode_json(st, 0) .. "\n")

  local lua_code = string.format([[
-- Generado por Revelation Settings (hyprland.lua)
return {
  monitor = { output = %q, mode = %q, position = %q, scale = %q },
  general = {
    gaps_in = %d, gaps_out = %d, gaps_workspaces = %d, border_size = %d,
    col = { active_border = %q, inactive_border = %q },
    resize_on_border = %s, no_focus_fallback = %s, allow_tearing = %s,
    snap = { enabled = %s, window_gap = %d, monitor_gap = %d, respect_gaps = %s },
  },
  decoration = {
    rounding_power = %d, rounding = %d,
    blur = {
      enabled = %s, size = %d, passes = %d, contrast = %.2f, vibrancy = %.2f, brightness = %.2f, popups = %s,
    },
    shadow = { enabled = %s, range = %d, color = %q },
    dim_inactive = %s, dim_strength = %.3f, dim_special = %.3f,
  },
  animations = {
    enabled = %s,
    speeds = { windowsIn = %d, windowsOut = %d, windowsMove = %d, workspaces = %d },
  },
  dwindle = { preserve_split = %s, smart_split = %s, smart_resizing = %s },
  input = {
    kb_layout = %q, numlock_by_default = %s, repeat_delay = %d, repeat_rate = %d, follow_mouse = %d,
    touchpad = { natural_scroll = %s, disable_while_typing = %s, clickfinger_behavior = %s, scroll_factor = %.2f },
  },
  misc = {
    disable_hyprland_logo = %s, disable_splash_rendering = %s, background_color = %q, vrr = %d,
    allow_session_lock_restore = %s, session_lock_xray = %s, focus_on_activate = %s,
  },
  xwayland = { force_zero_scaling = %s },
}
]],
    st.monitor.output, st.monitor.mode, st.monitor.position, st.monitor.scale,
    st.general.gaps_in, st.general.gaps_out, st.general.gaps_workspaces, st.general.border_size,
    st.general.active_border, st.general.inactive_border,
    tostring(st.general.resize_on_border), tostring(st.general.no_focus_fallback), tostring(st.general.allow_tearing),
    tostring(st.general.snap_enabled), st.general.window_gap, st.general.monitor_gap, tostring(st.general.respect_gaps),
    st.decoration.rounding_power, st.decoration.rounding,
    tostring(st.decoration.blur_enabled), st.decoration.blur_size, st.decoration.blur_passes,
    st.decoration.blur_contrast, st.decoration.blur_vibrancy, st.decoration.blur_brightness, tostring(st.decoration.blur_popups),
    tostring(st.decoration.shadow_enabled), st.decoration.shadow_range, st.decoration.shadow_color,
    tostring(st.decoration.dim_inactive), st.decoration.dim_strength, st.decoration.dim_special,
    tostring(st.animations.enabled),
    st.animations.windows_in_speed, st.animations.windows_out_speed, st.animations.windows_move_speed, st.animations.workspaces_speed,
    tostring(st.dwindle.preserve_split), tostring(st.dwindle.smart_split), tostring(st.dwindle.smart_resizing),
    st.input.kb_layout, tostring(st.input.numlock_by_default), st.input.repeat_delay, st.input.repeat_rate, st.input.follow_mouse,
    tostring(st.input.natural_scroll), tostring(st.input.disable_while_typing), tostring(st.input.clickfinger_behavior), st.input.scroll_factor,
    tostring(st.misc.disable_hyprland_logo), tostring(st.misc.disable_splash_rendering), st.misc.background_color, st.misc.vrr,
    tostring(st.misc.allow_session_lock_restore), tostring(st.misc.session_lock_xray), tostring(st.misc.focus_on_activate),
    tostring(st.xwayland.force_zero_scaling)
  )

  local ok_lua = write_atomic(lua_override_path(), lua_code)
  if apply_live then
    apply_hyprctl(st)
    status_msg = (ok_json and ok_lua) and "Guardado y aplicado en Hyprland" or "Error al guardar"
  else
    status_msg = (ok_json and ok_lua) and "Guardado (hyprland_override.lua)" or "Error al guardar"
  end
end

function M.on_key(key)
  if key == "Escape" then
    status_msg = ""
  end
  return false
end

function M.render(ctx)
  local accent = ctx.accent
  local UI = ctx.UI
  local st = load_state()
  seed_inputs(st)

  local blocks = {
    UI.card({
      UI.slider("hl_gaps_in", "Gaps internos (" .. st.general.gaps_in .. "px)", st.general.gaps_in, 0, 32, 1, accent, function(v) st.general.gaps_in = math.floor(v) end),
      UI.slider("hl_gaps_out", "Gaps externos (" .. st.general.gaps_out .. "px)", st.general.gaps_out, 0, 40, 1, accent, function(v) st.general.gaps_out = math.floor(v) end),
      UI.slider("hl_gaps_ws", "Gaps workspaces (" .. st.general.gaps_workspaces .. "px)", st.general.gaps_workspaces, 0, 120, 2, accent, function(v) st.general.gaps_workspaces = math.floor(v) end),
      UI.slider("hl_border_sz", "Borde (" .. st.general.border_size .. "px)", st.general.border_size, 0, 8, 1, accent, function(v) st.general.border_size = math.floor(v) end),
      UI.field("Borde activo", "hl_border_act", "rgba(44464f77)", st.general.active_border),
      UI.field("Borde inactivo", "hl_border_in", "rgba(1a1b2033)", st.general.inactive_border),
      UI.switch("hl_resize_b", "Redimensionar en borde", st.general.resize_on_border, accent, function(ch) st.general.resize_on_border = ch end),
      UI.switch("hl_tearing", "Allow tearing", st.general.allow_tearing, accent, function(ch) st.general.allow_tearing = ch end),
      UI.switch("hl_snap", "Snap habilitado", st.general.snap_enabled, accent, function(ch) st.general.snap_enabled = ch end),
    }),

    UI.card({
      UI.slider("hl_round", "Rounding (" .. st.decoration.rounding .. "px)", st.decoration.rounding, 0, 36, 1, accent, function(v) st.decoration.rounding = math.floor(v) end),
      UI.slider("hl_round_pow", "Rounding power (" .. st.decoration.rounding_power .. ")", st.decoration.rounding_power, 1, 6, 1, accent, function(v) st.decoration.rounding_power = math.floor(v) end),
      UI.switch("hl_blur", "Blur activo", st.decoration.blur_enabled, accent, function(ch) st.decoration.blur_enabled = ch end),
      UI.slider("hl_blur_sz", "Blur size (" .. st.decoration.blur_size .. ")", st.decoration.blur_size, 1, 16, 1, accent, function(v) st.decoration.blur_size = math.floor(v) end),
      UI.slider("hl_blur_pass", "Blur passes (" .. st.decoration.blur_passes .. ")", st.decoration.blur_passes, 1, 6, 1, accent, function(v) st.decoration.blur_passes = math.floor(v) end),
      UI.slider("hl_blur_vib", string.format("Blur vibrancy (%.2f)", st.decoration.blur_vibrancy), st.decoration.blur_vibrancy, 0, 1, 0.05, accent, function(v) st.decoration.blur_vibrancy = tonumber(string.format("%.2f", v)) end),
      UI.switch("hl_shadow", "Sombras", st.decoration.shadow_enabled, accent, function(ch) st.decoration.shadow_enabled = ch end),
      UI.switch("hl_dim", "Atenuar inactivas", st.decoration.dim_inactive, accent, function(ch) st.decoration.dim_inactive = ch end),
      UI.slider("hl_dim_val", string.format("Dim strength (%.3f)", st.decoration.dim_strength), st.decoration.dim_strength, 0, 0.3, 0.005, accent, function(v) st.decoration.dim_strength = tonumber(string.format("%.3f", v)) end),
    }),

    UI.card({
      UI.switch("hl_anim", "Animaciones activas", st.animations.enabled, accent, function(ch) st.animations.enabled = ch end),
      UI.slider("hl_anim_ws", "Velocidad workspaces (" .. st.animations.workspaces_speed .. ")", st.animations.workspaces_speed, 1, 15, 1, accent, function(v) st.animations.workspaces_speed = math.floor(v) end),
      UI.switch("hl_dwindle_ps", "Preserve split", st.dwindle.preserve_split, accent, function(ch) st.dwindle.preserve_split = ch end),
      UI.switch("hl_xwayland_z", "XWayland zero scaling", st.xwayland.force_zero_scaling, accent, function(ch) st.xwayland.force_zero_scaling = ch end),
    }),

    UI.card({
      UI.field("Layout teclado", "hl_kb_layout", "latam", st.input.kb_layout),
      UI.slider("hl_rep_delay", "Repeat delay (" .. st.input.repeat_delay .. "ms)", st.input.repeat_delay, 120, 600, 10, accent, function(v) st.input.repeat_delay = math.floor(v) end),
      UI.slider("hl_rep_rate", "Repeat rate (" .. st.input.repeat_rate .. ")", st.input.repeat_rate, 10, 80, 1, accent, function(v) st.input.repeat_rate = math.floor(v) end),
      UI.switch("hl_nat_scroll", "Natural scroll", st.input.natural_scroll, accent, function(ch) st.input.natural_scroll = ch end),
      UI.slider("hl_scroll_f", string.format("Scroll factor (%.2f)", st.input.scroll_factor), st.input.scroll_factor, 0.2, 2.5, 0.05, accent, function(v) st.input.scroll_factor = tonumber(string.format("%.2f", v)) end),
      UI.field("Fondo misc", "hl_bg_color", "rgba(121318FF)", st.misc.background_color),
      UI.slider("hl_vrr", "VRR (" .. st.misc.vrr .. ")", st.misc.vrr, 0, 2, 1, accent, function(v) st.misc.vrr = math.floor(v) end),
    }),

    UI.card({
      UI.field("Monitor output", "hl_mon_out", "eDP-1 / HDMI-A-1", st.monitor.output),
      UI.field("Monitor mode", "hl_mon_mode", "preferred", st.monitor.mode),
      UI.field("Monitor pos", "hl_mon_pos", "auto", st.monitor.position),
      UI.field("Monitor scale", "hl_mon_scale", "1", st.monitor.scale),
      Row {
        width = "fill",
        padding = { top = 10, bottom = 10, left = 14, right = 14 },
        gap = 8,
        align = "center",
        Button {
          text = "Guardar override",
          height = 32,
          padding = 8,
          radius = 8,
          color = "#ffffff18",
          text_color = "#f5f5f7ff",
          onClick = function() save_and_apply(false) end,
        },
        Button {
          text = "Aplicar en vivo (hyprctl)",
          height = 32,
          padding = 8,
          radius = 8,
          color = accent,
          text_color = "#ffffffff",
          onClick = function() save_and_apply(true) end,
        },
      },
    }),
  }

  if status_msg ~= "" then
    table.insert(blocks, Text { text = status_msg, size = 12, color = "#a1a1a6ff" })
  end

  return blocks
end

return M