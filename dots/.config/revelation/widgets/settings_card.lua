-- ~/.config/revelation/widgets/settings_card.lua
local SettingsCard = {}

function SettingsCard.divider(color, vertical)
  if vertical then
    return Column { width = 1, height = "fill", background = color or "#ffffff18" }
  end
  return Column { width = "fill", height = 1, background = color or "#ffffff14" }
end

function SettingsCard.group(rows, opts)
  opts = opts or {}
  local items = {}
  for i, r in ipairs(rows or {}) do
    if i > 1 then
      items[#items + 1] = SettingsCard.divider(opts.divider_color, false)
    end
    items[#items + 1] = r
  end

  return Column {
    width = opts.width or "fill",
    gap = 0,
    radius = opts.radius or 12,
    background = opts.background or "#262629e6",
    border_color = opts.border_color or "#ffffff18",
    border_width = opts.border_width or 1,
    align = "start",
    children = items,
  }
end

return SettingsCard