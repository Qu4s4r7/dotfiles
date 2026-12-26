-- modules/about/init.lua
local function split_lines_approx(text, max_chars)
  local lines = {}
  local current = ""
  for word in tostring(text):gmatch("%S+") do
    if current == "" then
      current = word
    elseif #current + 1 + #word <= max_chars then
      current = current .. " " .. word
    else
      lines[#lines + 1] = current
      current = word
    end
  end
  if current ~= "" then
    lines[#lines + 1] = current
  end
  if #lines == 0 then
    lines[1] = ""
  end
  return lines
end

local function format_uptime(seconds)
  local s = math.max(0, math.floor(tonumber(seconds) or 0))
  local days = math.floor(s / 86400)
  local hours = math.floor((s % 86400) / 3600)
  local mins = math.floor((s % 3600) / 60)

  if days > 0 then
    return string.format("%dd %dh %dm", days, hours, mins)
  end
  if hours > 0 then
    return string.format("%dh %dm", hours, mins)
  end
  return string.format("%dm", mins)
end

local function clean_cpu(model)
  if not model or model == "" then
    return "AMD Ryzen 7 5700U"
  end
  return model:gsub("%s+with Radeon.*", ""):gsub("%s+Radeon.*", "")
end

local function info_row(label, value)
  local lines = split_lines_approx(value, 24)
  local value_children = {}
  for i, line in ipairs(lines) do
    value_children[i] = Text {
      text = line,
      size = 12,
      color = "#a1a1a6ff",
      text_align = "left",
    }
  end

  return Row {
    width = 290,
    gap = 12,
    align = "center",
    justify = "space-between",
    Text {
      text = label,
      width = 100,
      size = 12,
      bold = true,
      color = "#e5e5e7ff",
      text_align = "right",
    },
    Column {
      gap = 2,
      align = "end",
      justify = "start",
      children = value_children,
    },
  }
end

local LAPTOP_SVG_PATH = "assets/icons/about-laptop.svg"
local show_more_info = false

return {
  name = "about",
  window = {
    kind = "toplevel",
    app_id = "revelation-about",
    title = "Acerca de este equipo",
    decorations = false,
    width = 340,
    height = 540,
    interactive = true,
    live = true,
  },

  on_key = function(key)
    if key == "Escape" then
      Window.close("about")
    end
  end,

  render = function()
    local sys = System or {}

    local model_name = (sys.model and sys.model ~= "") and sys.model or "IdeaPad 3 15ALC6"
    local cpu_name = clean_cpu(sys.cpuModel)
    local gpu_name = (sys.gpuModel and sys.gpuModel ~= "") and sys.gpuModel or "AMD Radeon Lucienne"

    local mem_total = tonumber(sys.memoryTotalGb) or 0
    local mem_used = tonumber(sys.memoryUsedGb) or 0
    local mem_str = mem_total > 0
      and string.format("%.1f / %.1f GB", mem_used, mem_total)
      or "8.0 GB"

    local serial_str = (sys.serial and sys.serial ~= "" and sys.serial ~= "None" and sys.serial ~= "To be filled by O.E.M.")
      and sys.serial
      or "PF-REVELATION"

    local os_str = (sys.osName and sys.osName ~= "") and sys.osName or "Arch Linux"
    local kernel_str = (sys.kernel and sys.kernel ~= "") and sys.kernel or "Linux"
    local desktop_str = (sys.desktop and sys.desktop ~= "") and sys.desktop or "Hyprland"
    local uptime_str = format_uptime(sys.uptimeSeconds)

    local subtitle = (config.about and config.about.subtitle) or "Ryzen 7, 2026"
    local brand_title = (config.about and config.about.title) or "Lenovo IdeaPad 3"

    local rows = {
      info_row("Processor", cpu_name),
      info_row("Graphics", gpu_name),
      info_row("Memory", mem_str),
      info_row("Serial number", serial_str),
      info_row("OS", os_str),
    }

    if show_more_info then
      rows[#rows + 1] = info_row("Kernel", kernel_str)
      rows[#rows + 1] = info_row("Session", desktop_str)
      rows[#rows + 1] = info_row("Uptime", uptime_str)
    end

    return Column {
      width = "fill",
      height = "fill",
      radius = 12,
      background = "#2b2b2bf2",
      border_color = "#ffffff24",
      border_width = 1,
      padding = { top = 14, bottom = 18, left = 18, right = 18 },
      gap = 12,
      align = "center",
      justify = "space-between",

      TrafficLights.row {
        window = "about",
        size = 15,
        gap = 7,
        minimize_color = "#555557ff",
        minimize_hover = "#555557ff",
        maximize_color = "#555557ff",
        maximize_hover = "#555557ff",
      },

      -- Icono de laptop + título y subtítulo
      Column {
        width = "fill",
        gap = 8,
        align = "center",
        Svg {
          path = LAPTOP_SVG_PATH,
          width = 210,
          height = 134,
        },
        Column {
          gap = 3,
          align = "center",
          Text {
            text = brand_title,
            size = 24,
            bold = true,
            color = "#f5f5f7ff",
          },
          Text {
            text = subtitle .. " · " .. model_name,
            size = 12,
            color = "#8e8e93ff",
          },
        },
      },

      -- Especificaciones con salto de línea controlado
      Column {
        width = "fill",
        gap = 6,
        align = "center",
        children = rows,
      },

      -- Botón More Info... y pie legal
      Column {
        width = "fill",
        gap = 10,
        align = "center",
        Button {
          text = show_more_info and "Less Info..." or "More Info...",
          padding = { top = 5, bottom = 5, left = 14, right = 14 },
          radius = 6,
          color = "#636366ff",
          hover_color = "#78787cff",
          text_color = "#ffffffff",
          on_click = function()
            show_more_info = not show_more_info
          end,
        },
        Column {
          gap = 2,
          align = "center",
          Text {
            text = "System Profile · revelation",
            size = 10,
            color = "#6e6e73ff",
          },
          Text {
            text = "™ and © 2026 qu4s4r. All Rights Reserved.",
            size = 10,
            color = "#636366ff",
          },
        },
      },
    }
  end,
}