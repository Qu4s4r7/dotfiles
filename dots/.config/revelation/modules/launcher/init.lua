local colors = config.colors or {}
local menu_cfg = config.menu or {}
local rounding = config.rounding or {}
local dock = config.dock or {}
local launcher_cfg = config.launcher or {}
local font_cfg = config.font or {}
local font_sizes = font_cfg.pixelSize or {}
local font_family = font_cfg.family and font_cfg.family.main or nil

local SEARCH_ID = "launcher-search"
local SCROLL_ID = "launcher-applications"
local GRID_COLUMNS = 6
local CELL_WIDTH = 104
local ROW_HEIGHT = 104
local COL_GAP = 10
local ROW_GAP = 12
local LAUNCHER_WIDTH = 740
local LAUNCHER_HEIGHT = 480
local OUTER_PADDING = 14
local SCROLL_PADDING = 6

local SCROLL_HEIGHT = LAUNCHER_HEIGHT - (OUTER_PADDING * 2) - 44 - 12 - (SCROLL_PADDING * 2)

local applications = {}
local selected_index = 1
local last_query = ""

local SELECTED_COLOR = colors.accent or "#2b82f6"
local CARD_BG = colors.backgroundMenu or colors.background or "#1c1c1e"
local SURFACE_BG = colors.background or "#262629"
local TEXT_COLOR = colors.text or "#ffffff"
local MUTED_COLOR = "#8e8e93"

local function pop_utf8_char(str)
    if not str or str == "" then
        return ""
    end

    local ok, len = pcall(utf8.len, str)
    if ok and len and len > 0 then
        if len == 1 then
            return ""
        end
        local offset = utf8.offset(str, len)
        if offset and offset > 1 then
            return str:sub(1, offset - 1)
        end
    end

    return str:sub(1, -2)
end

local function safeIconNode(app, is_selected)
    local icon_name = app.icon or "application-x-executable"

    if icon_name == "hwloc" then
        icon_name = "application-x-executable"
    end

    return Svg {
        icon = icon_name,
        width = 46,
        height = 46,
        color = is_selected and TEXT_COLOR or nil,
    }
end

local function appButton(app, index)
    local selected = index == selected_index

    local ok, icon_widget = pcall(safeIconNode, app, selected)
    if not ok or not icon_widget then
        icon_widget = Svg {
            icon = "application-x-executable",
            width = 46,
            height = 46,
        }
    end

    return Button {
        width = CELL_WIDTH,
        height = ROW_HEIGHT,
        padding = 6,
        radius = rounding.medium or rounding.small or 10,
        color = selected and SELECTED_COLOR or "transparent",
        hover_color = selected and SELECTED_COLOR or "#ffffff16",
        pressed_color = "#ffffff24",

        Column {
            width = "fill",
            height = "fill",
            align = "center",
            justify = "center",
            gap = 6,

            icon_widget,

            Text {
                text = app.name,
                size = font_sizes.small or 12,
                font = font_family,
                color = TEXT_COLOR,
                align = "center",
            },
        },

        onClick = function()
            selected_index = index
            Applications.launch(app.id)
            Window.close("launcher")
        end,
    }
end

local function move_selection(offset)
    if #applications == 0 then
        selected_index = 1
        return
    end

    selected_index = math.max(
        1,
        math.min(#applications, selected_index + offset)
    )
end

local function launch_selected()
    local app = applications[selected_index]

    if not app then
        return
    end

    Applications.launch(app.id)
    Window.close("launcher")
end

return {
    name = "launcher",

    window = {
        layer = "overlay",
        anchor = "all",
        width = 0,
        height = 0,
        exclusive = false,
        interactive = true,
    },

    on_key = function(key)
        if key == "Escape" then
            Window.close("launcher")

        elseif key == "BackSpace" or key == "Delete" then
            local current = Input.get(SEARCH_ID) or ""
            Input.set(SEARCH_ID, pop_utf8_char(current))

        elseif key == "Left" then
            move_selection(-1)

        elseif key == "Right" then
            move_selection(1)

        elseif key == "Up" then
            move_selection(-GRID_COLUMNS)

        elseif key == "Down" then
            move_selection(GRID_COLUMNS)

        elseif key == "Return" or key == "KP_Enter" then
            launch_selected()
        end
    end,

    render = function()
        local query = Input.get(SEARCH_ID) or ""

        if query ~= last_query then
            last_query = query
            selected_index = 1
        end

        applications = Applications.list(query)

        if selected_index > #applications then
            selected_index = math.max(1, #applications)
        end

        local grid_children = {
            columns = GRID_COLUMNS,
            cell_width = CELL_WIDTH,
            cell_height = ROW_HEIGHT,
            column_gap = COL_GAP,
            row_gap = ROW_GAP,
            width = "fill",
            height = "auto",
        }

        for index, app in ipairs(applications) do
            table.insert(grid_children, appButton(app, index))
        end

        local top_bar = Row {
            width = "fill",
            height = 44,
            align = "center",
            gap = 10,

            TextField {
                id = SEARCH_ID,
                value = query,
                placeholder = "Buscar aplicaciones...",
                width = 240,
                height = 38,
                size = font_sizes.normal or 14,
                padding = 10,
                radius = rounding.medium or rounding.small or 10,
                background = SURFACE_BG,
                text_color = TEXT_COLOR,
                placeholder_color = MUTED_COLOR,
            },

            Spacer {
                width = "fill",
            },

            Text {
                text = "Aplicaciones",
                size = font_sizes.large or 18,
                font = font_family,
                color = TEXT_COLOR,
            },

            Spacer {
                width = "fill",
            },

            Button {
                text = "×",
                width = 34,
                height = 34,
                padding = 4,
                radius = rounding.small or 8,
                size = font_sizes.large or 18,
                font = font_family,
                color = "transparent",
                hover_color = "#ffffff18",
                pressed_color = "#ffffff26",
                text_color = MUTED_COLOR,
                onClick = function()
                    Window.close("launcher")
                end,
            },
        }

        local card = Column {
            width = LAUNCHER_WIDTH,
            height = LAUNCHER_HEIGHT,
            padding = OUTER_PADDING,
            radius = rounding.large or rounding.medium or 14,
            background = CARD_BG,
            border_width = launcher_cfg.borderWidth
                or launcher_cfg.border_width
                or menu_cfg.borderWidth
                or menu_cfg.border_width
                or dock.borderWidth
                or dock.border_width
                or 1,
            border_color = launcher_cfg.borderColor
                or launcher_cfg.border_color
                or menu_cfg.borderColor
                or menu_cfg.border_color
                or dock.borderColor
                or dock.border_color
                or "#ffffff10",
            border_center_color = launcher_cfg.borderCenterColor
                or launcher_cfg.border_center_color
                or menu_cfg.borderCenterColor
                or menu_cfg.border_center_color
                or dock.borderCenterColor
                or dock.border_center_color
                or colors.outline
                or "#7fd4ec38",
            gap = 12,

            top_bar,

            Rectangle {
                width = "fill",
                height = 1,
                color = "#ffffff14",
            },

            ScrollView {
                id = SCROLL_ID,
                width = "fill",
                height = SCROLL_HEIGHT,
                padding = SCROLL_PADDING,

                Grid(grid_children),
            },
        }

        return Item {
            width = "fill",
            height = "fill",

            Row {
                width = "fill",
                height = "fill",
                align = "center",
                justify = "center",
                card,
            },
        }
    end,
}