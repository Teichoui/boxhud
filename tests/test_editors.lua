local support = require('tests.support')
package.preload['mq.icons'] = function() return setmetatable({}, { __index = function() return '' end, }) end
package.preload['ImGui'] = function() return {} end
package.preload['lfs'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol, ImGuiTabBarFlags = enum, enum, enum
local clicked = nil
local shown = {}
ImGui = setmetatable({
    Button = function(label) return label == clicked end,
    SmallButton = function(label) table.insert(shown, label) return false end,
    RadioButton = function(_, value) return value, false end,
}, { __index = function() return function() end end, })
local helpers = require('utils.uihelpers')
helpers.HelpMarker = function() end
helpers.DrawLabelAndTextInput = function(_, _, value) return value end
helpers.DrawCheckBox = function(_, _, value) return value end
helpers.DrawComboBox = function(_, value) return value end
local saves = 0
require('settings.settings').SaveSettings = function() saves = saves + 1 end
require('impl.window')
require('impl.column')
require('impl.configurationpanel')
local state = support.state
state.PeerSource = 'actors'

local window = require('classes.config.window')({ Name = 'default', Tabs = {}, Locked = false, })
clicked = '##lockdefault'
window:drawTabs()
assert(window.Locked and saves == 1, 'Locking a window must be saved')
window:drawTabs()
assert(not window.Locked and saves == 2, 'Unlocking a window must be saved')

local builtIn = {}
state.Settings = { Columns = { Name = builtIn, }, Properties = {}, Windows = {}, Tabs = {}, Colors = {}, }
local panel = { Name = 'default', clearSelection = function() end, }
clicked = 'Save##newcolumndefault'
local input = require('classes.inputs.columninput')()
input.Type = 2
input.Action = '/sit'
input.Name = 'Name'
input:draw(400, panel)
assert(state.Settings.Columns.Name == builtIn and saves == 2 and not input.Valid, 'The built-in Name column must not be replaced')
input.Name = 'Sit'
input:draw(400, panel)
assert(state.Settings.Columns.Sit and saves == 3, 'Other columns must still save')

state.Settings.Columns.Name = { IncludeLevel = true, }
local character = support.Character('alice', 'war')
for _, case in ipairs({ { { ['Me.Level'] = '125', }, 'Alice (125)##alice', }, { { Level = '125.00', }, 'Alice (125)##alice', }, { { ['Me.Level'] = '', }, 'Alice##alice', }, }) do
    character.Properties = case[1]
    shown = {}
    character:drawNameButton()
    assert(shown[1] == case[2], 'Unexpected name: ' .. tostring(shown[1]))
end

local pattern = nil
local filedialog = require('utils.imguifiledialog')
filedialog.is_file_selector_open = function() return true end
filedialog.draw_file_selector = function(_, filePattern) pattern = filePattern end
clicked = nil
require('classes.config.configurationpanel')('default'):drawImport()
assert(('settings.lua'):find(pattern) and not ('settings.lua.bak'):find(pattern) and not ('settingsxlua'):find(pattern), 'Only .lua files must be listed')
