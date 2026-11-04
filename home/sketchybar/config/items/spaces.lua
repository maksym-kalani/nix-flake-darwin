local colors = require("colors").sections.spaces
local icons = require "icons"
local icon_map = require "helpers.icon_map"

local function add_spaces(spaces)
  if not spaces:match("%S") then
    -- launchd can start SketchyBar before AeroSpace is ready.
    sbar.exec("sleep 1; aerospace list-workspaces --all 2>/dev/null", add_spaces)
    return
  end

  for space_name in spaces:gmatch "[^\r\n]+" do
    local space = sbar.add("item", "space." .. space_name, {
      icon = {
        string = space_name .. " " .. icons.separators.right,
        color = colors.icon.color,
        highlight_color = colors.icon.highlight,
        padding_left = 8,
        padding_right = 4,
      },
      label = {
        font = "sketchybar-app-font-bg:Regular:12.0",
        string = "—",
        color = colors.label.color,
        highlight_color = colors.label.highlight,
        y_offset = -1,
        padding_right = 12,
      },
      click_script = "aerospace workspace " .. space_name,
    })

    local function update_windows()
      sbar.exec("aerospace list-windows --format %{app-name} --workspace " .. space_name, function(windows)
        local no_app = true
        local icon_line = ""
        for app in windows:gmatch "[^\r\n]+" do
          no_app = false
          local lookup = icon_map[app]
          local icon = ((lookup == nil) and icon_map["default"] or lookup)
          icon_line = icon_line .. " " .. icon
        end
        sbar.animate("tanh", 10, function()
          space:set { label = no_app and " —" or icon_line }
        end)
      end)
    end

    space:subscribe("aerospace_workspace_change", function(env)
      local selected = env.FOCUSED_WORKSPACE == space_name
      space:set {
        icon = { highlight = selected },
        label = { highlight = selected },
      }

      if selected then
        sbar.animate("tanh", 8, function()
          space:set {
            background = {
              shadow = {
                distance = 0,
              },
            },
            y_offset = -4,
            padding_left = 8,
            padding_right = 0,
          }
          space:set {
            background = {
              shadow = {
                distance = 4,
              },
            },
            y_offset = 0,
            padding_left = 4,
            padding_right = 4,
          }
        end)
      end
      update_windows()
    end)

    space:subscribe("aerospace_focus_change", function()
      update_windows()
    end)

    space:subscribe("space_windows_change", function()
      update_windows()
    end)

    space:subscribe("mouse.clicked", function()
      sbar.animate("tanh", 8, function()
        space:set {
          background = {
            shadow = {
              distance = 0,
            },
          },
          y_offset = -4,
          padding_left = 8,
          padding_right = 0,
        }
        space:set {
          background = {
            shadow = {
              distance = 4,
            },
          },
          y_offset = 0,
          padding_left = 4,
          padding_right = 4,
        }
      end)
    end)
  end

  sbar.exec("aerospace list-workspaces --focused", function(focused)
    sbar.trigger("aerospace_workspace_change", {
      FOCUSED_WORKSPACE = focused:match("[^\r\n]+"),
    })
  end)
end

sbar.exec("aerospace list-workspaces --all 2>/dev/null", add_spaces)

local spaces_indicator = sbar.add("item", {
  icon = {
    padding_left = 15,
    padding_right = 15,
    string = icons.switch.on,
    color = colors.indicator,
  },
  label = {
    drawing = false,
  },
})

spaces_indicator:subscribe("swap_menus_and_spaces", function()
  local currently_on = spaces_indicator:query().icon.value == icons.switch.on
  spaces_indicator:set {
    icon = currently_on and icons.switch.off or icons.switch.on,
  }
end)

spaces_indicator:subscribe("mouse.clicked", function()
  sbar.animate("tanh", 8, function()
    spaces_indicator:set {
      background = {
        shadow = {
          distance = 0,
        },
      },
      y_offset = -4,
      padding_left = 8,
      padding_right = 0,
    }
    spaces_indicator:set {
      background = {
        shadow = {
          distance = 4,
        },
      },
      y_offset = 0,
      padding_left = 4,
      padding_right = 4,
    }
  end)
  sbar.trigger "swap_menus_and_spaces"
end)
