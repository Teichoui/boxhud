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
state.Settings = { Columns = { Name = builtIn, }, Properties = {}, Windows = {}, Tabs = {}, Colors = { NotInZone = { 1, 0, 0, }, }, }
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
local character = support.Character('alice')
character.ClassName = 'war'
for _, case in ipairs({ { { ['Me.Level'] = '125', }, 'Alice (125)##alice', }, { { Level = '125.00', }, 'Alice (125)##alice', }, { { ['Me.Level'] = '', }, 'Alice##alice', }, }) do
    character.Properties = case[1]
    shown = {}
    character:drawNameButton()
    assert(shown[1] == case[2], 'Unexpected name: ' .. tostring(shown[1]))
end

local dragDelta = 5
ImGui.GetCursorPos = function() return 0, 0 end
ImGui.IsItemActive = function() return true end
ImGui.GetMouseDragDelta = function() return dragDelta, 0 end
for _, value in ipairs({ 5, { x = 5, y = 0, }, }) do
    dragDelta = value
    local dragPanel = require('classes.config.configurationpanel')('default')
    dragPanel:drawSplitter(8, 200, 135)
    assert(dragPanel.LeftPaneSize == 205, 'The divider must work whether MQ returns two numbers or a position')
end

require('impl.tab')
local payload = nil
local tabForm = require('classes.inputs.tabinput')()
tabForm.Columns, tabForm.ColumnCount = { 'one', 'two', }, 2
ImGui.BeginDragDropSource = function() return true end
ImGui.SetDragDropPayload = function(_, value) payload = payload or value end
clicked = nil
tabForm:draw(400, panel)
assert(payload == 'default|1')
ImGui.BeginDragDropSource = function() return false end
local target = 0
ImGui.BeginDragDropTarget = function() target = target + 1 return target % 2 == 0 end
for _, case in ipairs({ { 'other|1', 'one,two', }, { 'default|5', 'one,two', }, { 3, 'one,two', }, { 'default|1', 'two,one', }, }) do
    ImGui.AcceptDragDropPayload = function() return { Data = case[1], } end
    tabForm:draw(400, panel)
    assert(table.concat(tabForm.Columns, ',') == case[2] and #tabForm:toTab().Columns == 2, 'Only a column dragged inside the same form may move')
end
ImGui.BeginDragDropTarget = function() return false end

local pattern = nil
local filedialog = require('utils.ImGuiFileDialog')
filedialog.isFileSelectorOpen = function() return true end
filedialog.drawFileSelector = function(_, filePattern) pattern = filePattern end
clicked = nil
require('classes.config.configurationpanel')('default'):drawImport()
assert(('settings.lua'):find(pattern) and not ('settings.lua.bak'):find(pattern) and not ('settingsxlua'):find(pattern), 'Only .lua files must be listed')
local panelType = require('classes.config.configurationpanel')
filedialog.isFileSelectorOpen = function() return false end
filedialog.getFilename = function() return 'other.lua' end
ImGui.BeginTable = function() return true end
ImGui.GetContentRegionAvail = function() return 300 end
ImGui.Checkbox = function(_, value) assert(type(value) == 'boolean') return true end
ImGuiTableFlags, ImGuiTableColumnFlags = enum, enum
bit32 = { bor = function() return 0 end, }
printErr = function() end
for _, contents in ipairs({ { Properties = 'x', Columns = 5, }, { Properties = { A = 'x', [1] = {}, B = { Type = 'Spawn', }, }, Columns = { C = 1, }, }, }) do
    loadfile = function() return function() return contents end end
    local importPanel = panelType('default')
    importPanel:drawImport()
    importPanel:drawImport()
    assert(importPanel.importedSettings, 'A malformed import file must not end the script')
    assert(not importPanel.importedSettings.Properties.A)
end

state.Settings.Properties.hp = { Type = 'Observed', }
clicked = 'Save##newcolumndefault'
local columnInput = require('classes.inputs.columninput')()
columnInput.Name = 'Health'
helpers.DrawColorEditor = function(_, value) return value end
columnInput.OwnColor = true
columnInput.Properties = { { 'war', 'hp', }, { 'war', 'hp', }, }
columnInput:draw(400, panel)
assert(not state.Settings.Columns.Health, 'Duplicate classes must not be saved')
columnInput.Properties = { { '', 'hp', }, }
columnInput:draw(400, panel)
assert(not state.Settings.Columns.Health, 'A blank class must not be saved')
columnInput.Properties = { { 'all', 'hp', }, }
columnInput:draw(400, panel)
assert(state.Settings.Columns.Health.Color[1] == 1, 'A white column color must be saved')

local propertyInput = require('classes.inputs.propertyinput')()
require('impl.property')
propertyInput.DependsOnName, propertyInput.DependsOnValue, propertyInput.Inverse, propertyInput.FromIDProperty = 'a', 'b', true, 'c'
propertyInput.Type = 3
local spawn = propertyInput:toProperty()
assert(spawn.FromIDProperty == 'c' and not spawn.DependsOnName and not spawn.DependsOnValue and not spawn.Inverse, 'Changing the type must drop fields it does not use')
propertyInput.Type = 1
assert(propertyInput:toProperty().DependsOnName == 'a' and not propertyInput:toProperty().FromIDProperty)

state.PeerSource = 'netbots'
require('impl.tab')
state.Settings.Windows.default = require('classes.config.window')({ Name = 'default', Tabs = { 'First', }, })
clicked = 'Save##newtabdefault'
local tabInput = require('classes.inputs.tabinput')()
tabInput.Name = 'Second'
tabInput:draw(400, panel)
assert(table.concat(state.Settings.Windows.default.Tabs, ',') == 'First,Second', 'A new NetBots tab must be shown in the window')
state.Settings.Windows.default.Tabs = { 'First', }
tabInput.EditedName = 'Second'
tabInput:draw(400, panel)
tabInput:draw(400, panel)
assert(table.concat(state.Settings.Windows.default.Tabs, ',') == 'First,Second' and #state.Settings.Tabs == 1, 'Saving a hidden NetBots tab must show it once')
ImGui.SmallButton = function(label) return label == 'Delete##Second' end
panel.SelectedItem = 1
state.Settings.Tabs[1]:draw(panel)
assert(#state.Settings.Tabs == 0 and table.concat(state.Settings.Windows.default.Tabs, ',') == 'First', 'A NetBots tab must be deletable')
