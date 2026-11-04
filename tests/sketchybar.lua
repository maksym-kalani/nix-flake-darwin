-- Load the config with a fake SketchyBar API. Never send commands to the live bar.
local items = {}
local scripts = {}
local workspace_attempts = 0
local pending_retries = {}
local bar
local config_started = false
local config_finished = false
local event_loop_started = false
local counter = 0
local sbar = {}

function sbar.add(kind, name, properties, bracket_properties)
  if kind == "bracket" and type(name) == "string" then
    properties = bracket_properties
  elseif type(name) ~= "string" then
    properties = properties or (type(name) == "table" and name) or {}
    counter = counter + 1
    name = kind .. ".test." .. counter
  end
  if name == "space.A" then
    assert(properties.label.font == "sketchybar-app-font-bg:Regular:12.0")
  end
  local item = { properties = properties or {}, subscriptions = {} }
  function item:set(values)
    for key, value in pairs(values) do
      self.properties[key] = value
    end
  end
  function item:subscribe(events, callback)
    if type(events) == "string" then events = { events } end
    for _, event in ipairs(events) do
      self.subscriptions[event] = callback
    end
  end
  item.name = name
  items[name] = item
  return item
end

function sbar.exec(command, callback)
  scripts[#scripts + 1] = command
  if callback then
    if command == "aerospace list-workspaces --all 2>/dev/null"
        or command == "sleep 1; aerospace list-workspaces --all 2>/dev/null" then
      local function complete_query()
        workspace_attempts = workspace_attempts + 1
        callback(workspace_attempts < 3 and "" or "A\nB\n")
      end
      if command:match("^sleep 1;") then
        pending_retries[#pending_retries + 1] = complete_query
      else
        complete_query()
      end
    elseif command == "aerospace list-workspaces --focused" then
      callback("A\n")
    elseif command:match("aerospace list%-windows") then
      callback("Safari\nZed\n")
    else
      error("Unexpected command in config test: " .. command)
    end
  end
end

function sbar.trigger(event, env)
  for _, item in pairs(items) do
    local callback = item.subscriptions[event]
    if callback then callback(env) end
  end
end

function sbar.bar(properties) bar = properties end
function sbar.default() end
function sbar.begin_config() config_started = true end
function sbar.end_config() config_finished = true end
function sbar.event_loop() event_loop_started = true end
function sbar.animate(_, _, callback) callback() end

package.preload.sketchybar = function() return sbar end
os.execute = function() error("Config must not build or execute helpers at startup") end

require "helpers"
require "init"

assert(config_started and config_finished and event_loop_started)
assert(workspace_attempts == 1 and not items["space.A"])
assert(items["widgets.battery"], "AeroSpace readiness must not block the rest of the bar")
assert(#pending_retries == 1)
table.remove(pending_retries, 1)()
assert(not items["space.A"] and #pending_retries == 1, "Keep retrying while AeroSpace is unavailable")
table.remove(pending_retries, 1)()
assert(workspace_attempts == 3 and #pending_retries == 0, "Stop retrying after workspaces are loaded")
assert(items["space.A"].properties.icon.highlight, "Initialize the active workspace without a workspace change")
assert(not items["space.B"].properties.icon.highlight)
assert(items["space.A"].properties.label:match(":safari:"), "Initialize app icons at startup")
assert(bar.height == 40 and bar.margin == 12 and bar.corner_radius == 12)
assert(items["space.A"] and items["space.B"])
assert(items["space.A"].properties.click_script == "aerospace workspace A")
assert(items["menu.1"].properties.click_script == "$CONFIG_DIR/helpers/menus/bin/menus -s 1")
assert(items["menu.padding"].properties.background.drawing == false)
assert(items["widgets"] and items["widgets"].properties.background.drawing == true)
assert(not items["widget.padding"], "A spacer here lands between the spaces indicator and workspace 1")
assert(items["widgets.volume"] and items["widgets.wifi"] and items["widgets.battery"])
assert(not items["widgets.messages"], "Keep the Messages widget disabled")

local space = items["space.A"]
space.subscriptions.aerospace_workspace_change({ FOCUSED_WORKSPACE = "A" })
assert(space.properties.icon.highlight and space.properties.label:match(":safari:"))
assert(space.properties.label:match(":zed:"))
assert(require("helpers.default_font").text == "SF Pro")
assert(require("helpers.default_font").numbers == "SF Mono")

local found_network_provider = false
for _, script in ipairs(scripts) do
  if script:find("$CONFIG_DIR/helpers/event_providers/network_load/bin/network_load", 1, true) then
    found_network_provider = true
  end
end
assert(found_network_provider)
print("SketchyBar config test passed (no live commands)")
