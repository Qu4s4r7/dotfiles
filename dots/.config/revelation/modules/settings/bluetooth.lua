-- modules/settings/bluetooth.lua
local M = {}

local ICON_DIR = "assets/icons/"

local selected_address = nil
local show_available_devices = true
local status_message = ""
local did_initial_refresh = false

local function device_icon(dev, is_active)
  if dev.icon and dev.icon ~= "" then
    if dev.icon:find("^/") or dev.icon:find("%.svg$") then
      return dev.icon
    end
  end

  if is_active then
    return ICON_DIR .. "bluetooth-active-symbolic.svg"
  end

  return ICON_DIR .. "bluetooth-symbolic.svg"
end

local function refresh_bt_state()
  pcall(function()
    if Bluetooth and Bluetooth.refresh then
      Bluetooth.refresh()
    end
    if Bluetooth and Bluetooth.update then
      Bluetooth.update()
    end
  end)
end

local function connect_to_device(dev)
  if not dev or not dev.address or dev.address == "" then
    return
  end

  status_message = "Conectando..."
  local ok, err = pcall(function()
    Bluetooth.connect(dev.address)
  end)

  if not ok then
    status_message = tostring(err or "Error al conectar")
    return
  end

  selected_address = nil
  refresh_bt_state()
end

local function disconnect_device(dev)
  status_message = "Desconectando..."
  local ok, err = pcall(function()
    Bluetooth.disconnect(dev and dev.address or nil)
  end)

  if not ok then
    status_message = tostring(err or "Error al desconectar")
    return
  end

  refresh_bt_state()
end

local function forget_device(dev)
  if not dev or not dev.address or dev.address == "" then
    return
  end

  status_message = ""
  local ok, err = pcall(function()
    Bluetooth.forget(dev.address)
  end)

  if not ok then
    status_message = tostring(err or "Error al olvidar dispositivo")
    return
  end

  if selected_address == dev.address then
    selected_address = nil
  end

  refresh_bt_state()
end

function M.on_key(key)
  if key == "Escape" and selected_address then
    selected_address = nil
    status_message = ""
    return true
  end
  return false
end

local function device_row(dev, is_connected, ctx)
  local colors = ctx.colors
  local rounding = ctx.rounding
  local font_sizes = ctx.font_sizes
  local font_family = ctx.font_family
  local accent = ctx.accent

  local label = (dev.name and dev.name ~= "") and dev.name or dev.address
  local is_expanded = (not is_connected) and (selected_address == dev.address)

  local row_btn = Button {
    width = "fill",
    height = 40,
    padding = 10,
    radius = rounding.small or 8,
    color = is_expanded and "#ffffff14" or "transparent",
    hover_color = "#ffffff16",
    pressed_color = "#ffffff22",
    onClick = function()
      status_message = ""
      if is_connected then
        disconnect_device(dev)
        return
      end

      if selected_address == dev.address then
        selected_address = nil
      else
        selected_address = dev.address
      end
    end,
    Row {
      width = "fill",
      height = "fill",
      align = "center",
      gap = 10,
      Svg {
        path = device_icon(dev, is_connected or dev.paired),
        width = 18,
        height = 18,
        color = (is_connected or dev.paired) and accent or (colors.text or "#f5f5f7"),
      },
      Text {
        text = label,
        size = font_sizes.normal or 14,
        font = font_family,
        color = colors.text or "#f5f5f7",
      },
      Spacer { width = "fill" },
      Text {
        text = is_connected and "Conectado" or (dev.paired and "Vinculado" or ""),
        size = font_sizes.small or 11,
        font = font_family,
        color = is_connected and accent or "#8e8e93",
      },
    },
  }

  if not is_expanded then
    return row_btn
  end

  local actions = {
    Button {
      text = dev.paired and "Conectar" or "Vincular",
      width = "fill",
      height = 30,
      padding = 4,
      radius = rounding.small or 8,
      size = font_sizes.small or 12,
      font = font_family,
      color = accent,
      hover_color = accent,
      pressed_color = accent,
      onClick = function()
        connect_to_device(dev)
      end,
    },
  }

  if dev.paired then
    table.insert(actions, Button {
      text = "Olvidar",
      width = 76,
      height = 30,
      padding = 4,
      radius = rounding.small or 8,
      size = font_sizes.small or 12,
      font = font_family,
      color = "transparent",
      hover_color = "#ffffff18",
      pressed_color = "#ffffff26",
      onClick = function()
        forget_device(dev)
      end,
    })
  end

  table.insert(actions, Button {
    text = "Cancelar",
    width = 80,
    height = 30,
    padding = 4,
    radius = rounding.small or 8,
    size = font_sizes.small or 12,
    font = font_family,
    color = "transparent",
    hover_color = "#ffffff18",
    pressed_color = "#ffffff26",
    onClick = function()
      selected_address = nil
      status_message = ""
    end,
  })

  return Column {
    width = "fill",
    height = "auto",
    padding = 8,
    radius = rounding.small or 8,
    background = "#222225e6",
    gap = 8,
    row_btn,
    Row {
      width = "fill",
      gap = 6,
      table.unpack(actions),
    },
  }
end

function M.render(ctx)
  local font_sizes = ctx.font_sizes
  local font_family = ctx.font_family
  local accent = ctx.accent
  local UI = ctx.UI

  local state = Bluetooth or {}
  local bt_on = state.powered == true

  if not did_initial_refresh then
    did_initial_refresh = true
    refresh_bt_state()
    bt_on = state.powered == true
  end

  local connected_dev = state.connectedDevice
  local paired_list = state.pairedDevices or {}
  local available_list = state.availableDevices or {}
  local backend_error = state.lastError or ""
  local is_busy = state.busy == true

  if not is_busy and (status_message == "Conectando..." or status_message == "Desconectando...") then
    status_message = ""
  end

  -- Tarjeta 1: Interruptor + dispositivos vinculados
  local paired_rows = {
    Row {
      width = "fill",
      height = 44,
      padding = { top = 0, bottom = 0, left = 14, right = 14 },
      align = "center",
      justify = "space-between",
      Text {
        text = "Bluetooth",
        size = font_sizes.normal or 14,
        font = font_family,
        color = "#f5f5f7ff",
      },
      Switch {
        id = "settings-bluetooth-switch",
        value = bt_on,
        width = 42,
        height = 22,
        thumb_padding = 2,
        active_color = accent,
        inactive_color = "#ffffff2e",
        thumb_color = "#ffffff",
        onChange = function(checked)
          pcall(function()
            if Bluetooth and Bluetooth.enable then
              Bluetooth.enable(checked)
            end
          end)
          refresh_bt_state()
        end,
      },
    },
  }

  local has_paired_or_connected = false

  if bt_on and connected_dev then
    table.insert(paired_rows, device_row(connected_dev, true, ctx))
    has_paired_or_connected = true
  end

  if bt_on then
    for _, dev in ipairs(paired_list) do
      local is_same_connected = connected_dev and connected_dev.address == dev.address
      if not is_same_connected then
        table.insert(paired_rows, device_row(dev, dev.connected == true, ctx))
        has_paired_or_connected = true
      end
    end
  end

  if not has_paired_or_connected then
    table.insert(paired_rows, UI.info("Dispositivos", bt_on and "Sin dispositivos vinculados" or "Bluetooth desactivado"))
  end

  -- Tarjeta 2: Dispositivos disponibles
  local available_rows = {
    Button {
      width = "fill",
      height = 40,
      padding = { top = 0, bottom = 0, left = 14, right = 14 },
      radius = 0,
      color = "transparent",
      hover_color = "#ffffff10",
      onClick = function()
        show_available_devices = not show_available_devices
      end,
      Row {
        width = "fill",
        height = "fill",
        align = "center",
        Text {
          text = "Dispositivos disponibles",
          size = 13,
          font = font_family,
          color = "#f5f5f7ff",
        },
        Spacer { width = "fill" },
        Svg {
          path = show_available_devices
            and (ICON_DIR .. "chevron-down-symbolic.svg")
            or (ICON_DIR .. "chevron-up-symbolic.svg"),
          width = 14,
          height = 14,
          color = "#8e8e93",
        },
      },
    },
  }

  if bt_on and show_available_devices then
    local count = 0
    for _, dev in ipairs(available_list) do
      if not dev.paired and not dev.connected then
        table.insert(available_rows, device_row(dev, false, ctx))
        count = count + 1
      end
    end

    if count == 0 then
      table.insert(available_rows, UI.info("Estado", state.scanning and "Buscando dispositivos..." or "No hay dispositivos disponibles"))
    end
  end

  local blocks = {
    UI.card(paired_rows),
    UI.card(available_rows),
  }

  local msg_to_show = backend_error ~= "" and backend_error or status_message
  if msg_to_show ~= "" then
    table.insert(blocks, Text {
      text = msg_to_show,
      size = 12,
      color = backend_error ~= "" and "#f38ba8ff" or "#a1a1aaff",
    })
  end

  table.insert(blocks, UI.card({
    Button {
      width = "fill",
      height = 42,
      padding = { top = 0, bottom = 0, left = 14, right = 14 },
      radius = 0,
      text_align = "left",
      color = "transparent",
      hover_color = "#ffffff10",
      onClick = function()
        status_message = ""
        pcall(function()
          if Bluetooth and Bluetooth.scan then
            Bluetooth.scan()
          end
        end)
        refresh_bt_state()
      end,
      Row {
        width = "fill",
        height = "fill",
        align = "center",
        Text { text = "Buscar dispositivos", size = 13, color = "#f5f5f7ff" },
        Spacer { width = "fill" },
        Text { text = ">", size = 13, color = "#8e8e93ff" },
      },
    },
    Button {
      width = "fill",
      height = 42,
      padding = { top = 0, bottom = 0, left = 14, right = 14 },
      radius = 0,
      text_align = "left",
      color = "transparent",
      hover_color = "#ffffff10",
      onClick = function()
        os.execute("blueman-manager >/dev/null 2>&1 &")
      end,
      Row {
        width = "fill",
        height = "fill",
        align = "center",
        Text { text = "Ajustes avanzados (Blueman)...", size = 13, color = "#f5f5f7ff" },
        Spacer { width = "fill" },
        Text { text = ">", size = 13, color = "#8e8e93ff" },
      },
    },
  }))

  return blocks
end

return M